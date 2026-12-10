#!/usr/bin/env python3
"""Chạy thử đủ luồng cho MỌI CSDL có dữ liệu mà KHÔNG giữ lại dữ liệu:
crawl vào data/testcdc -> nạp iceberg.testcdc -> đối chiếu số dòng -> xóa bảng -> xóa file. Chỉ giữ kết quả (số liệu, lỗi).

  cd src/analytics_crawler && python3 run_testcdc.py [--limit N] [--workers N] [--sample N]
  --sample N: mỗi bảng chỉ lấy tối đa N dòng (kiểm luồng chạy được, không kiểm trọn dữ liệu)
  python3 run_testcdc.py --report
Chạy lại thì bỏ qua CSDL đã đạt, thử lại CSDL lỗi. CSDL nhỏ làm trước. Token hết hạn: tự chờ token mới trong .env.
Cần scan.jsonl (scan.py) và container ioc-airflow, ioc-trino đang chạy.
"""
import json
import logging
import os
import shutil
import subprocess
import sys
import threading
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
WORK = ROOT / "data" / "testcdc"
# đặt trước khi import config: thư mục tạm riêng, nén, không giới hạn tổng ghi (file bị xóa ngay), dừng khi ổ còn < 8 GB
os.environ.update(DATA_DIR=str(WORK), ROWS_DIR=str(WORK / "raw"), STORAGE_MODE="gzip", MAX_DATA_GB="0", MIN_FREE_GB="8")
SAMPLE = int(sys.argv[sys.argv.index("--sample") + 1]) if "--sample" in sys.argv else 0
os.environ["SAMPLE_ROWS"] = str(SAMPLE)

import disk_guard  # noqa: E402
from client import ApiClient, AuthError  # noqa: E402
from crawlers.database import crawl_database  # noqa: E402
from storage import Store  # noqa: E402

SCAN = ROOT / "data" / "crawl" / "scan.jsonl"
RESULT = WORK / "ket-qua.jsonl"


def done_results():
    """Kết quả mới nhất của mỗi CSDL (CSDL lỗi được chạy lại thì dòng sau thay dòng trước)."""
    rows = map(json.loads, RESULT.read_text(encoding="utf-8").splitlines()) if RESULT.exists() else []
    return list({x["id"]: x for x in rows}.values())


def report():
    r = done_results()
    ok = [x for x in r if x["ok"]]
    print(f"đã chạy {len(r)} CSDL: đạt {len(ok)}, lỗi {len(r) - len(ok)}")
    print(f"  bảng: {sum(x.get('tables', 0) for x in r):,} | dòng lấy: {sum(x.get('rows_file', 0) for x in r):,} "
          f"| dòng vào Iceberg: {sum(x.get('rows_loaded', 0) for x in r):,}")
    if sampled := sum(bool(x.get("sample")) for x in r):
        print(f"  trong đó {sampled} CSDL chạy chế độ lấy mẫu (không tải trọn dữ liệu)")
    for x in [x for x in r if not x["ok"]][:10]:
        print(f"  LỖI {x['name'][:50]}: {x['why'][:140]}")


def main():
    if "--report" in sys.argv:
        return report()
    arg = lambda name, d: int(sys.argv[sys.argv.index(name) + 1]) if name in sys.argv else d
    logging.basicConfig(level=logging.ERROR, format="%(asctime)s %(message)s")
    WORK.mkdir(parents=True, exist_ok=True)
    dbs = [x for x in map(json.loads, SCAN.read_text(encoding="utf-8").splitlines()) if x.get("records", 0) > 0]
    done = {x["id"] for x in done_results() if x["ok"]}  # CSDL lỗi (vd mạng rớt) được chạy lại
    todo = sorted((d for d in dbs if d["id"] not in done), key=lambda d: d["records"])[:arg("--limit", None)]
    print(f"cần chạy {len(todo)} CSDL (đã xong {len(done)})", flush=True)
    client, store = ApiClient(), Store()
    loader = subprocess.Popen(["docker", "exec", "-i", "-w", "/opt/loader", "ioc-airflow", "/opt/venv/bin/python", "testcdc_loader.py"],
                              stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
    lock, stop, count = threading.Lock(), threading.Event(), [0]

    def load(db_id):
        with lock:  # 1 tiến trình nạp, lần lượt: tránh làm nghẽn Trino (máy ít RAM)
            loader.stdin.write(f"/data/testcdc/raw/db/{db_id}\n")
            loader.stdin.flush()
            while True:
                line = loader.stdout.readline()
                if not line:
                    stop.set()
                    raise RuntimeError("tiến trình nạp đã dừng")
                if line.startswith("KQ "):
                    return json.loads(line[3:])

    def one(d):
        if stop.is_set():
            return
        problem = disk_guard.problem()
        # disk_guard đo ổ ảo WSL; Docker và swap thật nằm trên ổ C của Windows nên phải đo cả ổ đó
        if not problem and os.path.isdir("/mnt/c") and shutil.disk_usage("/mnt/c").free < 8e9:
            problem = f"Ổ C chỉ còn {shutil.disk_usage('/mnt/c').free / 1e9:.1f}GB trống (< 8GB)"
        if problem:
            print("DỪNG:", problem, flush=True)
            stop.set()
            return
        t0, folder = time.time(), WORK / "raw" / "db" / d["id"]
        try:
            summary = crawl_database(client, store, {"id": d["id"], "displayName": d["name"]}, with_rows=True, force=True)
            res = load(d["id"]) if folder.exists() else {"errors": ["không có dữ liệu tải về"]}
            why = "; ".join(res.get("errors", []))
            if summary["status"] not in ("OK", "MISMATCH"):
                why = f"crawl {summary['status']}: {summary.get('message', '')} {why}"
            if res.get("rows_file") != res.get("rows_loaded"):
                why = f"lệch số dòng file/Iceberg {why}"
            rec = {"id": d["id"], "name": d["name"], "ok": not why, "why": why, "crawl": summary["status"], "sample": SAMPLE,
                   **{k: res.get(k, 0) for k in ("tables", "rows_file", "rows_loaded")}, "seconds": round(time.time() - t0, 1)}
        except AuthError:
            print("DỪNG: token hết hạn và không có token mới", flush=True)
            stop.set()
            return
        except Exception as e:  # noqa: BLE001
            rec = {"id": d["id"], "name": d["name"], "ok": False, "why": f"{type(e).__name__}: {str(e)[:200]}"}
        finally:
            shutil.rmtree(folder, ignore_errors=True)  # không giữ dữ liệu
        with lock:
            with RESULT.open("a", encoding="utf-8") as f:
                f.write(json.dumps(rec, ensure_ascii=False) + "\n")
            count[0] += 1
            if count[0] % 50 == 0:
                print(f"  {count[0]}/{len(todo)}", flush=True)

    with ThreadPoolExecutor(arg("--workers", 3)) as pool:
        list(pool.map(one, todo))
    loader.stdin.close()
    report()


if __name__ == "__main__":
    sys.exit(main() or 0)
