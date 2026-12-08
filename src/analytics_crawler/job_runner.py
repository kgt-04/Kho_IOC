"""Theo dõi 1 lần chạy (job): đăng ký, đếm tiến độ, trạng thái cuối, xử lý SIGTERM/SIGINT.
Mọi sự kiện log (INFO+) của crawler được ghi vào bảng events qua JobLogHandler."""
import json
import logging
import os
import signal
import threading
import time
from concurrent.futures import ThreadPoolExecutor

import disk_guard

log = logging.getLogger("job")


class JobLogHandler(logging.Handler):
    """Ghi log vào jobs.sqlite. extra={'step','db_id'} -> cột step/db_id."""

    def __init__(self, jobs, job_id):
        super().__init__(logging.INFO)
        self.jobs, self.job_id = jobs, job_id

    def emit(self, r):
        if r.name.startswith(("httpx", "httpcore", "hpack")):
            return
        try:
            msg = r.getMessage()
            if r.exc_info:
                msg += " | " + "".join(logging.Formatter().formatException(r.exc_info).splitlines()[-1:])
            self.jobs.add_event(self.job_id, r.levelname, getattr(r, "step", r.name),
                                getattr(r, "db_id", None), msg)
        except Exception:  # noqa: BLE001 - log lỗi không được làm sập crawl
            self.handleError(r)


class JobRun:
    def __init__(self, jobs, job_id, kind, params):
        self.jobs, self.id = jobs, job_id
        self.stop = threading.Event()
        self.auth_error = None
        self.stop_reason = None
        self._lock = threading.Lock()
        self._counts, self._done, self._inflight = {}, 0, {}
        jobs.update_job(job_id, kind=kind, params=json.dumps(params, ensure_ascii=False),
                        pid=os.getpid(), status="running", started=time.time(), updated=time.time())
        for sig in (signal.SIGTERM, signal.SIGINT):
            signal.signal(sig, self._on_signal)
        log.info("Job %s bắt đầu (%s) params=%s", job_id, kind, params, extra={"step": "job"})

    def _on_signal(self, *_):
        log.warning("Nhận tín hiệu dừng: các CSDL đang chạy sẽ hoàn tất rồi job dừng",
                    extra={"step": "job"})
        self.stop.set()

    def run(self, dbs, fn, workers):
        self.jobs.update_job(self.id, total=len(dbs))
        log.info("Sẽ xử lý %d CSDL với %d luồng", len(dbs), workers, extra={"step": "job"})
        with ThreadPoolExecutor(max_workers=workers) as ex:
            list(ex.map(lambda d: self._one(d, fn), dbs))
        if self.auth_error:
            raise self.auth_error

    def _one(self, d, fn):
        if not self.stop.is_set() and (why := disk_guard.problem()):
            self.stop_reason = self.stop_reason or why
            log.error("Dừng job để bảo vệ đĩa: %s", why, extra={"step": "disk"})
            self.stop.set()
        if self.stop.is_set():
            return self._count(d, "STOPPED")
        name = d.get("displayName") or d.get("name") or d["id"]
        self._track(d["id"], name)
        try:
            res = fn(d)
        except Exception as e:  # noqa: BLE001
            if type(e).__name__ == "AuthError":
                self.auth_error = e
                self.stop.set()
                log.error("Token hết hạn (401) — dừng job, checkpoint đã lưu", extra={"step": "auth"})
                res = {"status": "AUTH_ERROR"}
            else:
                res = {"status": "ERROR", "db_id": d["id"], "name": name, "message": str(e)}
        self._track(d["id"], None)
        if res.get("status") not in ("SKIPPED", "AUTH_ERROR") and res.get("db_id"):
            self.jobs.save_result(res, self.id)
        self._count(d, res.get("status", "ERROR"))

    def _track(self, db_id, name):
        with self._lock:
            if name:
                self._inflight[db_id] = name
            else:
                self._inflight.pop(db_id, None)
            self.jobs.update_job(self.id, current=json.dumps(list(self._inflight.values()),
                                                             ensure_ascii=False), updated=time.time())

    def _count(self, d, status):
        with self._lock:
            self._counts[status] = self._counts.get(status, 0) + 1
            self._done += 1
            self.jobs.update_job(self.id, done=self._done, counts=json.dumps(self._counts),
                                 updated=time.time())

    def set_waiting_token(self, waiting: bool):
        self.jobs.update_job(self.id, status="waiting_token" if waiting else "running", updated=time.time())

    def finish(self, error=None):
        status = ("auth_error" if self.auth_error else "failed" if error
                  else "stopped" if self.stop.is_set() else "done")
        log.info("Job kết thúc: %s %s", status, self._counts, extra={"step": "job"})
        self.jobs.update_job(self.id, status=status, finished=time.time(), updated=time.time(),
                             error=str(error) if error else str(self.auth_error or self.stop_reason or "") or None,
                             current="[]")
