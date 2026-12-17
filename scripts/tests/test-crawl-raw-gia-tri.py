#!/usr/bin/env python3
"""Đối chiếu TỪNG GIÁ TRỊ giữa file tải từ analytics và bảng raw (luồng crawl chỉ đối chiếu số dòng), rồi xóa sạch.

  python3 scripts/tests/test-crawl-raw-gia-tri.py <từ khóa tên CSDL> [<từ khóa> ...]   # mỗi từ khóa lấy CSDL nhiều dòng nhất

An toàn khi chạy song song run_crawl_flow.py: id trong tên bảng là "kiemthuN" (không phải hex) nên macro crawl_union và
drop_raw_orphans không đụng tới. Mỗi bảng lấy tối đa 1.000 dòng.
"""
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
WORK = ROOT / "data" / "crawl_flow" / "thu-nghiem"
os.environ.update(DATA_DIR=str(WORK), ROWS_DIR=str(WORK / "raw"), STORAGE_MODE="gzip", MAX_DATA_GB="0", MIN_FREE_GB="8",
                  SAMPLE_ROWS="1000")
sys.path.insert(0, str(ROOT / "src" / "analytics_crawler"))

from client import ApiClient  # noqa: E402
from crawlers.database import crawl_database  # noqa: E402
from storage import Store  # noqa: E402

# chạy trong container: nạp bằng đúng hàm của luồng, đọc lại bảng raw, so đa tập các dòng, xóa bảng
CHECK = r'''
import collections, json, sys
from pathlib import Path
sys.path.insert(0, "/opt/loader")
import lakehouse_writer as lake
from crawl_flow_loader import handle
from crawl_names import raw_table
from testcdc_loader import lines, value
from crawl_names import slug
args = json.loads(sys.argv[1])
cur = lake.connect().cursor()
res = handle(cur, {"cmd": "load", **args})
report = {"errors": res["errors"], "tables": 0, "rows": 0, "cells": 0, "diff": []}
expected = collections.defaultdict(list)
for path in sorted(Path(args["folder"]).glob("tables/*/rows.jsonl.gz")):
    name = raw_table(args["db_name"], args["db_id"], path.parent.name)
    for row in lines(path):
        expected[name].append({slug(k)[:100]: value(v) for k, v in row.items()})
for name in res["tables"]:
    try:
        cur.execute(f'select * from iceberg.raw."{name}"')
        got = cur.fetchall()
        cols = [d[0] for d in cur.description]
        norm = lambda d: json.dumps([d.get(c) for c in cols], ensure_ascii=False)
        a = collections.Counter(map(norm, expected[name]))
        b = collections.Counter(norm(dict(zip(cols, r))) for r in got)
        lost = sorted({k for d in expected[name] for k in d} - set(cols))
        report["tables"] += 1
        report["rows"] += len(got)
        report["cells"] += len(got) * len(cols)
        if a != b or lost:
            report["diff"].append(f"{name.split('__')[-1]}: thiếu {sum((a - b).values())} dòng, thừa {sum((b - a).values())}, mất cột {lost[:5]}")
    finally:
        lake.q(cur, f'drop table if exists iceberg.raw."{name}"')
print("KQ " + json.dumps(report, ensure_ascii=False))
'''


def main():
    scan = [x for x in map(json.loads, (ROOT / "data/crawl/scan.jsonl").read_text(encoding="utf-8").splitlines()) if x.get("records", 0) > 0]
    client, store, failed = ApiClient(), Store(), 0
    for i, word in enumerate(sys.argv[1:]):
        found = sorted((d for d in scan if word.lower() in (d["name"] or "").lower()), key=lambda d: -d["records"])
        if not found:
            print(f"{word}: không có CSDL")
            continue
        d, folder = found[0], WORK / "raw" / "db" / found[0]["id"]
        try:
            crawl_database(client, store, {"id": d["id"], "displayName": d["name"]}, with_rows=True, force=True)
            args = {"db_id": f"kiemthu{i}", "db_name": d["name"], "folder": f"/data/crawl_flow/thu-nghiem/raw/db/{d['id']}"}
            p = subprocess.run(["docker", "exec", "-i", "-w", "/opt/loader", "ioc-airflow", "/opt/venv/bin/python", "-", json.dumps(args)],
                               input=CHECK, capture_output=True, text=True)
            out = [ln for ln in p.stdout.splitlines() if ln.startswith("KQ ")]
            r = json.loads(out[-1][3:]) if out else {"errors": [p.stderr[-300:]], "tables": 0, "rows": 0, "cells": 0, "diff": []}
        finally:
            shutil.rmtree(folder, ignore_errors=True)
        ok = not r["errors"] and not r["diff"] and r["tables"] > 0
        failed += not ok
        print(f"{'ĐẠT ' if ok else 'LỖI '} {d['name'][:60]}: {r['tables']} bảng, {r['rows']:,} dòng, {r['cells']:,} ô"
              + "".join(f"\n      {x}" for x in (r["errors"] + r["diff"])[:6]), flush=True)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
