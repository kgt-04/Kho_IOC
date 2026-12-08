"""CLI (CHỈ ĐỌC): python main.py [--db ID|TÊN] [--force] [--limit N] [--with-rows] [--workers N]
[--job-id ID] [-v]. Mỗi lần chạy là 1 job: log/tiến độ ghi vào data/jobs.sqlite để UI theo dõi."""
import argparse
import logging
import time
import uuid

import config
from client import ApiClient, AuthError
from crawlers.database import crawl_database
from crawlers.tree import crawl_tree
from job_runner import JobLogHandler, JobRun
from jobs_store import JobsDb
from storage import Store


def _pick(dbs, key):
    """Chọn CSDL theo id chính xác, hoặc tên (không phân biệt hoa thường)."""
    k = key.strip().lower()
    hit = [d for d in dbs if d["id"].lower() == k]
    hit = hit or [d for d in dbs if k in {(d.get("displayName") or "").lower(), (d.get("name") or "").lower()}]
    hit = hit or [d for d in dbs if k in (d.get("displayName") or "").lower()]
    if len(hit) != 1:
        lines = "\n".join(f"  {d['id']}  {d.get('displayName')}" for d in hit[:20])
        raise SystemExit(f"Không tìm thấy CSDL '{key}'." if not hit else
                         f"'{key}' khớp {len(hit)} CSDL, hãy dùng id:\n{lines}")
    return hit


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--db", help="chỉ crawl 1 CSDL: id hoặc tên (displayName)")
    ap.add_argument("--force", action="store_true", help="crawl lại dù đã done")
    ap.add_argument("--limit", type=int, help="chỉ crawl N CSDL đầu (để thử)")
    ap.add_argument("--with-rows", action="store_true", help="lấy cả dữ liệu dòng")
    ap.add_argument("--store", choices=["full", "gzip", "none"],
                    help="lưu dòng dữ liệu: full (jsonl) | gzip | none (chỉ đếm, không ghi file)")
    ap.add_argument("--workers", type=int, default=config.CONCURRENCY)
    ap.add_argument("--job-id", default=time.strftime("j%Y%m%d-%H%M%S-") + uuid.uuid4().hex[:4])
    ap.add_argument("-v", "--verbose", action="store_true")
    a = ap.parse_args()

    logging.basicConfig(level=logging.DEBUG if a.verbose else logging.INFO,
                        format="%(asctime)s %(levelname)s %(name)s: %(message)s")
    logging.getLogger("httpx").setLevel(logging.WARNING)
    if a.store:
        config.STORAGE_MODE = a.store
    jobs = JobsDb()
    logging.getLogger().addHandler(JobLogHandler(jobs, a.job_id))
    run = JobRun(jobs, a.job_id, "db" if a.db else "all",
                 {"db": a.db, "with_rows": a.with_rows, "force": a.force, "limit": a.limit,
                  "store": config.STORAGE_MODE,
                  "workers": a.workers})
    error = None
    try:
        client, store = ApiClient(), Store()
        client.on_auth_wait, client.should_stop = run.set_waiting_token, run.stop.is_set
        log = logging.getLogger("job")
        log.info("Đang tải cây phân vùng...", extra={"step": "tree"})
        dbs = crawl_tree(client, store, use_cache=bool(a.db))
        log.info("Cây phân vùng: %d CSDL", len(dbs), extra={"step": "tree"})
        if a.db:
            try:
                dbs = _pick(dbs, a.db)
            except SystemExit:  # có thể cache cũ: tải lại cây rồi thử lần nữa
                dbs = _pick(crawl_tree(client, store), a.db)
            log.info("Đã chọn CSDL: %s", dbs[0].get("displayName"), extra={"step": "tree"})
        if a.limit:
            dbs = dbs[:a.limit]
        run.run(dbs, lambda d: crawl_database(client, store, d, a.with_rows, a.force), a.workers)
    except AuthError:
        pass  # JobRun đã ghi trạng thái auth_error
    except SystemExit as e:
        error = str(e.code)
        logging.getLogger("job").error("%s", error, extra={"step": "job"})
    except Exception as e:  # noqa: BLE001
        error = f"{type(e).__name__}: {e}"
        logging.getLogger("job").error("Job lỗi: %s", error, extra={"step": "job"}, exc_info=True)
    run.finish(error)
    if run.auth_error:
        raise SystemExit("401: token hết hạn. Lấy token mới, cập nhật .env rồi chạy lại (resume từ checkpoint).")
    if error:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
