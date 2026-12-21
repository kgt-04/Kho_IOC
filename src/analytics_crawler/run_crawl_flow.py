#!/usr/bin/env python3
"""Luồng đủ cho dữ liệu analytics.laocai.gov.vn, theo lô CSDL cùng họ, KHÔNG giữ dữ liệu sau khi kiểm:
  tải (data/crawl_flow) -> raw iceberg.raw.ext_analytics__* -> dbt silver (crawl_project, bỏ cột cá nhân) -> đối chiếu số dòng
  -> RETENTION: xóa dòng silver của lô, xóa bảng raw, xóa file tải về.

  cd src/analytics_crawler && python3 run_crawl_flow.py [--sample N] [--batch N] [--limit N] [--only TỪ-KHÓA] [--redo]
                                                        [--keep-silver] [--keep-raw] [--keep-cdc]
  python3 run_crawl_flow.py --report | --verify | --purge
--sample N: mỗi bảng chỉ lấy N dòng. --report: tiến độ. --verify: còn sót dữ liệu crawl nào không (kể cả file S3 mồ côi).
--purge: xóa mọi bảng silver, file S3 mồ côi và thư mục tải. --keep-*: chỉ để chẩn đoán. --keep-cdc: không tạm dừng cdc_lam_moi.
Một CSDL chỉ "đạt" khi nạp được, mọi model của nó chạy xong và số dòng raw = silver; ngược lại nó được xếp chạy lại lần sau.
Cần token trong .env; hết hạn thì chờ token mới.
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

from crawl_flow_state import BATCHES, RESULT, ROOT, WORK, append, latest, report

arg = lambda name, d=None: sys.argv[sys.argv.index(name) + 1] if name in sys.argv else d
SAMPLE = int(arg("--sample", 0))
os.environ.update(DATA_DIR=str(WORK), ROWS_DIR=str(WORK / "raw"), STORAGE_MODE="gzip", MAX_DATA_GB="0", MIN_FREE_GB="8",
                  SAMPLE_ROWS=str(SAMPLE))
sys.path.insert(0, str(ROOT / "src" / "data_loader"))

import crawl_flow_cdc  # noqa: E402
import crawl_flow_dbt  # noqa: E402
import crawl_flow_pii  # noqa: E402
import disk_guard  # noqa: E402
from client import ApiClient, AuthError  # noqa: E402
from crawl_names import family, model_name_of_raw  # noqa: E402
from crawlers.database import crawl_database  # noqa: E402
from storage import Store  # noqa: E402

DOCKER = ["docker", "exec", "-i", "-w", "/opt/loader", "ioc-airflow", "/opt/venv/bin/python"]


def wait_trino(ask) -> bool:
    for _ in range(30):   # tối đa ~10 phút: Trino 1,5 GB hay tự khởi động lại khi hết bộ nhớ
        if ask(cmd="ping").get("ok"):
            return True
        print("Trino chưa trả lời, đợi 20 giây...", flush=True)
        time.sleep(20)
    return False


def why_not_ok(res, d_id, lech, failed_models) -> str:
    """Lý do một CSDL đã nạp xong vẫn chưa đạt: lệch số dòng raw/silver hoặc một model của nó lỗi."""
    if d_id[:8] in lech:
        return f"lệch raw {lech[d_id[:8]][0]} / silver {lech[d_id[:8]][1]}"
    bad = {model_name_of_raw(t) for t in res["tables"]} & set(failed_models)
    return "model dbt lỗi: " + ", ".join(sorted(bad))[:120] if bad else ""


def main():
    if "--report" in sys.argv:
        return report()
    logging.basicConfig(level=logging.ERROR)
    WORK.mkdir(parents=True, exist_ok=True)
    loader = subprocess.Popen(DOCKER + ["crawl_flow_loader.py"], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
    lock = threading.Lock()

    def ask(**cmd):
        with lock:
            loader.stdin.write(json.dumps(cmd) + "\n")
            loader.stdin.flush()
            while True:
                line = loader.stdout.readline()
                if not line:
                    raise RuntimeError("tiến trình nạp đã dừng")
                if line.startswith("KQ "):
                    return json.loads(line[3:])

    if "--verify" in sys.argv:
        return print(json.dumps(ask(cmd="verify_clean"), ensure_ascii=False, indent=1))
    if "--purge" in sys.argv:
        print("xóa silver:", ask(cmd="drop_silver"), "| xóa file S3 mồ côi:", ask(cmd="clean_orphans"))
        shutil.rmtree(WORK / "raw", ignore_errors=True)
        return print("kiểm lại:", ask(cmd="verify_clean"))
    scan = [x for x in map(json.loads, (ROOT / "data/crawl/scan.jsonl").read_text(encoding="utf-8").splitlines()) if x.get("records", 0) > 0]
    done = set() if "--redo" in sys.argv else {x["id"] for x in latest(RESULT) if x["ok"]}
    only = (arg("--only") or "").lower()
    todo = [d for d in scan if d["id"] not in done and only in (d["name"] or "").lower()]
    todo.sort(key=lambda d: (family(d["name"]), d["records"]))
    todo = todo[:int(arg("--limit", 10**9))]
    size = int(arg("--batch", 100))
    batches = [todo[i:i + size] for i in range(0, len(todo), size)]
    print(f"cần chạy {len(todo)} CSDL trong {len(batches)} lô (đã đạt {len(done)}); lấy mẫu: {SAMPLE or 'không'}", flush=True)
    if "--keep-cdc" not in sys.argv:
        crawl_flow_cdc.pause_while_running()
    client, store = ApiClient(), Store()
    stop = threading.Event()
    print("dọn bảng raw dở dang của lần chạy trước:", ask(cmd="drop_raw_orphans"), flush=True)

    for n, batch in enumerate(batches, 1):
        if stop.is_set():
            break
        if not wait_trino(ask):
            print("DỪNG: Trino không trả lời sau 10 phút", flush=True)
            break
        t0, results, loaded = time.time(), {}, {}

        def one(d):
            if stop.is_set():
                return
            problem = disk_guard.problem()
            if not problem and shutil.disk_usage("/mnt/c").free < 8e9:
                problem = "ổ C còn dưới 8 GB"
            if problem:
                print("DỪNG:", problem, flush=True)
                stop.set()
                return
            folder = WORK / "raw" / "db" / d["id"]
            row = {"id": d["id"], "name": d["name"], "family": family(d["name"])}
            try:
                s = crawl_database(client, store, {"id": d["id"], "displayName": d["name"]}, with_rows=True, force=True)
                res = ask(cmd="load", db_id=d["id"], db_name=d["name"], folder=f"/data/crawl_flow/raw/db/{d['id']}") if folder.exists() \
                    else {"errors": ["không có dữ liệu tải về"], "tables": []}
                loaded[d["id"]] = res
                why = "; ".join(res.get("errors", []))
                if s["status"] not in ("OK", "MISMATCH"):
                    why = f"crawl {s['status']} {why}"
                results[d["id"]] = {**row, "ok": not why, "why": why, "tables": len(res["tables"]), "rows_file": res.get("rows_file", 0),
                                    "rows_loaded": res.get("rows_loaded", 0), "sample": SAMPLE}
            except AuthError:
                print("DỪNG: token hết hạn", flush=True)
                stop.set()
            except Exception as e:  # noqa: BLE001
                results[d["id"]] = {**row, "ok": False, "why": f"{type(e).__name__}: {str(e)[:160]}"}
            finally:
                shutil.rmtree(folder, ignore_errors=True)   # RETENTION 1: xóa file tải về ngay

        with ThreadPoolExecutor(3) as pool:
            list(pool.map(one, batch))
        if stop.is_set() and not results:
            break
        t_load = time.time() - t0
        fam = family(batch[0]["name"])
        raw_tables = sorted({t for r in loaded.values() for t in r.get("tables", [])})
        names = sorted({model_name_of_raw(t) for t in raw_tables})
        ids = sorted({d["id"][:8] for d in batch if d["id"] in loaded})
        t1 = time.time()
        dbt = crawl_flow_dbt.run(names, n, fam) if names else {"ok": 0, "err": 0, "failed": []}
        t_dbt = time.time() - t1
        counted = ask(cmd="count", ids=ids, models=names) if names else {"rows": 0, "by_id": {}}
        silver = counted["rows"]
        lech = {k[:8]: [v.get("rows_loaded", 0), counted["by_id"].get(k[:8], 0)] for k, v in loaded.items()
                if v.get("rows_loaded", 0) != counted["by_id"].get(k[:8], 0)}   # [raw, silver] theo từng CSDL lệch
        for d_id, res in loaded.items():     # "đạt" = nạp được + model chạy xong + số dòng khớp; ngược lại xếp chạy lại lần sau
            why = why_not_ok(res, d_id, lech, dbt["failed"])
            if why and results[d_id]["ok"]:
                results[d_id].update(ok=False, why=why)
        pii_new = sum(crawl_flow_pii.record(r.get("pii_suspects", {}), fam) for r in loaded.values())
        rows_raw = sum(r.get("rows_loaded", 0) for r in loaded.values())
        if "--keep-silver" not in sys.argv:
            ask(cmd="purge", ids=ids, models=names)         # RETENTION 2: không giữ dòng silver
        if "--keep-raw" not in sys.argv:                     # (--keep-raw chỉ để chẩn đoán)
            ask(cmd="drop_raw", tables=raw_tables)           # RETENTION 3: xóa bảng raw
        for r in results.values():
            append(RESULT, r)
        append(BATCHES, {"batch": f"{n}-{fam}-{batch[0]['id'][:6]}", "family": fam, "dbs": len(batch), "tables": len(raw_tables),
                         "models": len(names), "models_ok": dbt["ok"], "models_err": dbt["err"], "rows_loaded": rows_raw,
                         "silver_rows": silver, "lech": lech, "pii_cot_moi": pii_new, "seconds": round(time.time() - t0),
                         "giay_tai_va_nap": round(t_load), "giay_dbt": round(t_dbt)})   # biết thời gian nằm ở đâu: tải+nạp hay dbt
        flag = "" if silver == rows_raw and not dbt["err"] else "  <-- LỆCH/LỖI"
        print(f"lô {n}/{len(batches)} [{fam[:40]}] {len(batch)} CSDL, {len(names)} model ({dbt['ok']} đạt, {dbt['err']} lỗi), "
              f"raw {rows_raw:,} dòng, silver {silver:,} (tải+nạp {t_load:.0f}s, dbt {t_dbt:.0f}s){flag}" + (f", {pii_new} cột nghi cá nhân mới" if pii_new else ""), flush=True)
    loader.stdin.close()
    report()


if __name__ == "__main__":
    sys.exit(main() or 0)
