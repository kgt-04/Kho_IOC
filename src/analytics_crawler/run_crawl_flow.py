#!/usr/bin/env python3
"""Luồng đủ cho dữ liệu analytics.laocai.gov.vn, theo lô CSDL cùng họ, KHÔNG giữ dữ liệu sau khi kiểm:
  tải (data/crawl_flow) -> raw iceberg.raw.ext_analytics__* -> dbt silver (crawl_project, bỏ cột cá nhân) -> đối chiếu số dòng
  -> RETENTION: xóa dòng silver của lô, xóa bảng raw, xóa file tải về.

  cd src/analytics_crawler && python3 run_crawl_flow.py [--sample N] [--batch N] [--limit N] [--keep-silver] [--only TỪ-KHÓA]
  python3 run_crawl_flow.py --report | --purge        (--purge: xóa schema crawl_silver và thư mục tải)
--sample N: mỗi bảng chỉ lấy N dòng (kiểm model chạy được, không kiểm trọn dữ liệu). --keep-silver: giữ silver (dùng khi nạp thật).
Chạy lại thì bỏ qua CSDL đã đạt. Cần token trong .env; hết hạn thì chờ token mới.
"""
import json
import logging
import os
import re
import shutil
import subprocess
import sys
import threading
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
WORK = ROOT / "data" / "crawl_flow"
arg = lambda name, d=None: sys.argv[sys.argv.index(name) + 1] if name in sys.argv else d
SAMPLE = int(arg("--sample", 0))
os.environ.update(DATA_DIR=str(WORK), ROWS_DIR=str(WORK / "raw"), STORAGE_MODE="gzip", MAX_DATA_GB="0", MIN_FREE_GB="8",
                  SAMPLE_ROWS=str(SAMPLE))
sys.path.insert(0, str(ROOT / "src" / "data_loader"))

import disk_guard  # noqa: E402
from client import ApiClient, AuthError  # noqa: E402
from crawl_names import model_name  # noqa: E402
from crawlers.database import crawl_database  # noqa: E402
from storage import Store  # noqa: E402

RESULT = WORK / "ket-qua.jsonl"
BATCHES = WORK / "ket-qua-lo.jsonl"
MODELS = ROOT / "src" / "dbt_lakehouse" / "crawl_project" / "models" / "silver"
DOCKER = ["docker", "exec", "-i", "-w", "/opt/loader", "ioc-airflow", "/opt/venv/bin/python"]


def family(name: str) -> str:
    n = re.sub(r"_v\d.*$", "", name or "", flags=re.I)
    return re.sub(r"\s*[-–]\s*(Xã|Phường|P\.|X\.).*$", "", n).strip().lower()


def latest(path):
    rows = map(json.loads, path.read_text(encoding="utf-8").splitlines()) if path.exists() else []
    return list({(x.get("id") or x.get("batch")): x for x in rows}.values())


def report():
    r, b = latest(RESULT), latest(BATCHES)
    ok = [x for x in r if x["ok"]]
    print(f"CSDL: {len(r)} đã chạy, {len(ok)} đạt, {len(r) - len(ok)} lỗi | lô: {len(b)}")
    print(f"dòng nạp raw: {sum(x.get('rows_loaded', 0) for x in r):,} | dòng ở silver (đối chiếu): {sum(x.get('silver_rows', 0) for x in b):,}")
    print(f"model chạy: {sum(x.get('models_ok', 0) for x in b)} đạt, {sum(x.get('models_err', 0) for x in b)} lỗi; "
          f"họ lỗi: {sorted({x['family'] for x in b if x.get('models_err') or x.get('silver_rows') != x.get('rows_loaded')})[:6]}")
    for x in [x for x in r if not x["ok"]][:6]:
        print(f"  LỖI {x['name'][:45]}: {x['why'][:120]}")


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

    if "--purge" in sys.argv:
        print("xóa silver:", ask(cmd="drop_silver"))
        shutil.rmtree(WORK / "raw", ignore_errors=True)
        return
    scan = [x for x in map(json.loads, (ROOT / "data/crawl/scan.jsonl").read_text(encoding="utf-8").splitlines()) if x.get("records", 0) > 0]
    done = set() if "--redo" in sys.argv else {x["id"] for x in latest(RESULT) if x["ok"]}
    only = (arg("--only") or "").lower()
    todo = [d for d in scan if d["id"] not in done and only in (d["name"] or "").lower()]
    todo.sort(key=lambda d: (family(d["name"]), d["records"]))
    todo = todo[:int(arg("--limit", 10**9))]
    size = int(arg("--batch", 100))
    batches = [todo[i:i + size] for i in range(0, len(todo), size)]
    print(f"cần chạy {len(todo)} CSDL trong {len(batches)} lô (đã đạt {len(done)}); lấy mẫu: {SAMPLE or 'không'}", flush=True)
    client, store = ApiClient(), Store()
    stop = threading.Event()
    print("dọn bảng raw dở dang của lần chạy trước:", ask(cmd="drop_raw_orphans"), flush=True)

    for n, batch in enumerate(batches, 1):
        if stop.is_set():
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
            try:
                s = crawl_database(client, store, {"id": d["id"], "displayName": d["name"]}, with_rows=True, force=True)
                res = ask(cmd="load", db_id=d["id"], db_name=d["name"], folder=f"/data/crawl_flow/raw/db/{d['id']}") if folder.exists() \
                    else {"errors": ["không có dữ liệu tải về"], "tables": []}
                loaded[d["id"]] = res
                why = "; ".join(res.get("errors", []))
                if s["status"] not in ("OK", "MISMATCH"):
                    why = f"crawl {s['status']} {why}"
                results[d["id"]] = {"id": d["id"], "name": d["name"], "family": family(d["name"]), "ok": not why, "why": why,
                                    "tables": len(res["tables"]), "rows_file": res.get("rows_file", 0),
                                    "rows_loaded": res.get("rows_loaded", 0), "sample": SAMPLE}
            except AuthError:
                print("DỪNG: token hết hạn", flush=True)
                stop.set()
            except Exception as e:  # noqa: BLE001
                results[d["id"]] = {"id": d["id"], "name": d["name"], "family": family(d["name"]), "ok": False,
                                    "why": f"{type(e).__name__}: {str(e)[:160]}"}
            finally:
                shutil.rmtree(folder, ignore_errors=True)   # RETENTION 1: xóa file tải về ngay

        with ThreadPoolExecutor(3) as pool:
            list(pool.map(one, batch))
        if stop.is_set() and not results:
            break
        raw_tables = sorted({t for r in loaded.values() for t in r.get("tables", [])})
        names = sorted({model_name_of(t) for t in raw_tables})
        ids = sorted({d["id"][:8] for d in batch if d["id"] in loaded})
        dbt = {"models_ok": 0, "models_err": 0}
        for name in names:   # bảng mới thêm trên trang sau lần quét: chưa có model, dbt -s sẽ lặng lẽ bỏ qua -> sinh ngay
            path = MODELS / f"{name}.sql"
            if not path.exists():
                path.write_text(f"-- sinh tự động bởi scripts/tools/generate-crawl-models.py, đừng sửa tay\n-- gom bảng: {name[3:]} "
                                f"(bảng mới, thêm khi chạy luồng)\n{{{{ crawl_union('{name[3:]}') }}}}\n", encoding="utf-8")
                print("  thêm model cho bảng mới:", name, flush=True)
        if names:
            p = subprocess.run(["docker", "exec", "-w", "/opt/dbt/crawl_project", "ioc-airflow", "/opt/venv/bin/dbt", "run",
                                "--project-dir", "/opt/dbt/crawl_project", "--profiles-dir", "/opt/dbt",
                                "--target-path", "/tmp/crawl-target", "--threads", "4", "-s", *names], capture_output=True, text=True)
            m = re.search(r"PASS=(\d+) WARN=\d+ ERROR=(\d+)", p.stdout)
            dbt = {"models_ok": int(m[1]) if m else 0, "models_err": int(m[2]) if m else len(names)}
            if not m:
                print(p.stdout[-500:], flush=True)
            failed = sorted(set(re.findall(r"(?:Database|Compilation|Runtime) Error in model (\S+)", p.stdout)))
            for attempt in (1, 2):   # Trino 1,5 GB hay quá tải khi gom nhiều bảng: thử lại model lỗi, từng cái một, nhẹ dần
                if not failed:
                    break
                time.sleep(20)
                p2 = subprocess.run(["docker", "exec", "ioc-airflow", "/opt/venv/bin/dbt", "run", "--project-dir", "/opt/dbt/crawl_project",
                                     "--profiles-dir", "/opt/dbt", "--target-path", "/tmp/crawl-target", "--threads", "1", "-s", *failed],
                                    capture_output=True, text=True)
                still = sorted(set(re.findall(r"(?:Database|Compilation|Runtime) Error in model (\S+)", p2.stdout)))
                print(f"  thử lại lần {attempt}: {len(failed)} model lỗi -> còn {len(still)}", flush=True)
                p.stdout += "\n" + p2.stdout
                failed = still
            dbt = {"models_ok": len(names) - len(failed), "models_err": len(failed)}
            lines = p.stdout.splitlines()   # giữ nội dung lỗi để chẩn đoán (raw sẽ bị xóa ngay sau lô)
            errs = ["\n".join(lines[i:i + 4]) for i, ln in enumerate(lines) if re.search(r"(Database|Compilation|Runtime) Error", ln)]
            if errs:
                with (WORK / "loi-dbt.log").open("a", encoding="utf-8") as f:
                    f.write(f"=== lô {n} {family(batch[0]['name'])}\n" + "\n".join(errs) + "\n")
        counted = ask(cmd="count", ids=ids, models=names) if names else {"rows": 0, "by_id": {}}
        silver = counted["rows"]
        lech = {k[:8]: [v.get("rows_loaded", 0), counted["by_id"].get(k[:8], 0)] for k, v in loaded.items()
                if v.get("rows_loaded", 0) != counted["by_id"].get(k[:8], 0)}   # [raw, silver] theo từng CSDL lệch
        rows_raw = sum(r.get("rows_loaded", 0) for r in loaded.values())
        if "--keep-silver" not in sys.argv:
            ask(cmd="purge", ids=ids, models=names)         # RETENTION 2: không giữ dòng silver
        if "--keep-raw" not in sys.argv:                     # (--keep-raw chỉ để chẩn đoán)
            ask(cmd="drop_raw", tables=raw_tables)           # RETENTION 3: xóa bảng raw
        with RESULT.open("a", encoding="utf-8") as f:
            for r in results.values():
                f.write(json.dumps(r, ensure_ascii=False) + "\n")
        fam = batch[0]["name"]
        with BATCHES.open("a", encoding="utf-8") as f:
            f.write(json.dumps({"batch": f"{n}-{family(fam)}-{batch[0]['id'][:6]}", "family": family(fam), "dbs": len(batch),
                                "tables": len(raw_tables), "models": len(names), **dbt, "rows_loaded": rows_raw,
                                "silver_rows": silver, "lech": lech, "seconds": round(time.time() - t0)}, ensure_ascii=False) + "\n")
        flag = "" if silver == rows_raw and not dbt["models_err"] else "  <-- LỆCH/LỖI"
        print(f"lô {n}/{len(batches)} [{family(fam)[:40]}] {len(batch)} CSDL, {len(names)} model ({dbt['models_ok']} đạt, "
              f"{dbt['models_err']} lỗi), raw {rows_raw:,} dòng, silver {silver:,}{flag}", flush=True)
    loader.stdin.close()
    report()


def model_name_of(raw: str) -> str:
    return "an_" + raw.split("__")[2]


if __name__ == "__main__":
    sys.exit(main() or 0)
