"""Khởi chạy / dừng job crawl (tiến trình con main.py) và phát hiện job chết."""
import json
import os
import re
import signal
import subprocess
import sys
import time
import uuid
from pathlib import Path

from jobs_store import parse_json

ROOT = Path(__file__).resolve().parent.parent
LOG_DIR = ROOT / "logs"
PROCS: dict[str, subprocess.Popen] = {}
ACTIVE = ("starting", "running", "waiting_token")


def _alive(job):
    p = PROCS.get(job["id"])
    if p is not None:
        return p.poll() is None
    try:
        os.kill(job["pid"], 0)
        return True
    except (OSError, TypeError):
        return False


def refresh(jobs, rows):
    """Job còn 'running' mà tiến trình đã chết -> crashed (kèm đuôi log stderr)."""
    for j in rows:
        if j["status"] in ACTIVE and not _alive(j):
            tail = ""
            try:
                tail = "\n".join((LOG_DIR / f"{j['id']}.log").read_text(errors="replace").splitlines()[-5:])
            except OSError:
                pass
            j.update(status="crashed", finished=time.time(), error=tail or "tiến trình đã thoát bất thường")
            jobs.update_job(j["id"], status="crashed", finished=j["finished"], error=j["error"])
    return rows


def launch(jobs, body: dict):
    kind = "db" if body.get("db") else "all"
    cmd = [sys.executable, "main.py"]
    if kind == "db":
        db = str(body["db"]).strip()
        if not 1 <= len(db) <= 200:
            raise ValueError("db phải dài 1–200 ký tự")
        cmd.append(f"--db={db}")
    if body.get("with_rows", True):
        cmd.append("--with-rows")
    if body.get("store") in ("full", "gzip", "none"):
        cmd.append(f"--store={body['store']}")
    if body.get("force"):
        cmd.append("--force")
    if body.get("limit"):
        cmd.append(f"--limit={int(body['limit'])}")
    for j in refresh(jobs, jobs.jobs(20)):
        if j["status"] in ACTIVE:
            p = parse_json(j["params"], {})
            if kind == "all" and j["kind"] == "all":
                raise RuntimeError(f"Đã có job crawl toàn bộ đang chạy ({j['id']})")
            if kind == "db" and p.get("db") == body["db"]:
                raise RuntimeError(f"CSDL này đang được crawl bởi job {j['id']}")
    job_id = "j" + time.strftime("%Y%m%d-%H%M%S-") + uuid.uuid4().hex[:4]
    cmd.append(f"--job-id={job_id}")
    LOG_DIR.mkdir(exist_ok=True)
    jobs.update_job(job_id, kind=kind, params=json.dumps(body, ensure_ascii=False),
                    status="starting", started=time.time(), updated=time.time())
    with open(LOG_DIR / f"{job_id}.log", "w") as errf:
        p = subprocess.Popen(cmd, cwd=ROOT, stdout=errf, stderr=subprocess.STDOUT,
                             start_new_session=True)
    PROCS[job_id] = p
    jobs.update_job(job_id, pid=p.pid)  # chỉ pid; status do main.py tự cập nhật -> running
    return job_id


def stop(jobs, job_id):
    j = jobs.job(job_id)
    if not j or not re.match(r"^j[\w-]+$", job_id):
        raise LookupError("Không có job")
    if j["status"] not in ACTIVE or not _alive(j):
        raise RuntimeError("Job không còn chạy")
    os.kill(j["pid"], signal.SIGTERM)
