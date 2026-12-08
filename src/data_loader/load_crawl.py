#!/usr/bin/env python3
"""Nạp kết quả crawler analytics (src/analytics_crawler) vào lakehouse: mỗi bảng nguồn -> iceberg.raw.ext_analytics__<csdl>__<bảng>.

  python load_crawl.py [--dir /data/crawl]      (chạy trong ioc-airflow bằng /opt/venv/bin/python)

Đọc <dir>/raw/db/<id>/{info,summary}.json và tables/<bảng>/rows.jsonl[.gz]. Mọi cột varchar (schema-on-read, như loader file).
Bảng không đổi (sha256 trùng) thì bỏ qua. Đối chiếu số dòng file <-> raw, ghi gov.ingest_log / gov.recon_result.
CHỈ nạp raw: dữ liệu có thể chứa thông tin cá nhân, chưa đưa lên silver/mart khi chưa phân loại cột.
"""
import argparse
import gzip
import json
import os
import re
import sys
import unicodedata
from pathlib import Path

import lakehouse_writer as lake

SOURCE = "analytics"


def slug(text: str) -> str:
    plain = unicodedata.normalize("NFKD", text.replace("đ", "d").replace("Đ", "D")).encode("ascii", "ignore").decode()
    return re.sub(r"[^a-z0-9]+", "_", plain.lower()).strip("_") or "khong_ten"


def read_rows(path: Path):
    """Trả (cột, dòng); giá trị lồng nhau giữ dạng JSON, thiếu giá trị là None."""
    opener = gzip.open if path.suffix == ".gz" else open
    with opener(path, "rt", encoding="utf-8") as f:
        items = [json.loads(line) for line in f if line.strip()]
    keys = list(dict.fromkeys(k for item in items for k in item))
    cols, seen = [], set()
    for k in keys:  # tên cột an toàn và không trùng (cũng không trùng cột kỹ thuật của loader)
        name = base = slug(k)
        n = 1
        while name in seen:
            n += 1
            name = f"{base}_{n}"
        seen.add(name)
        cols.append(name)
    value = lambda v: None if v is None else json.dumps(v, ensure_ascii=False) if isinstance(v, (dict, list, bool)) else str(v)
    return cols, [[value(item.get(k)) for k in keys] for item in items]


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--dir", default=os.path.join(os.environ.get("DATA_DIR", "/data"), "crawl"))
    root = Path(ap.parse_args().dir) / "raw" / "db"
    cur = lake.connect().cursor()
    lake.ensure_gov(cur)
    run_id, failed, loaded = lake.new_run_id(), 0, 0
    for summary_file in sorted(root.glob("*/summary.json")):
        summary = json.loads(summary_file.read_text(encoding="utf-8"))
        info_file = summary_file.with_name("info.json")
        info = json.loads(info_file.read_text(encoding="utf-8")).get("info", {}) if info_file.exists() else {}
        db = slug(info.get("name") or summary.get("name") or summary["db_id"])
        for t in summary.get("tables", []):
            folder = summary_file.parent / "tables" / t["table"]
            rows_file = next((p for p in (folder / "rows.jsonl.gz", folder / "rows.jsonl") if p.exists()), None)
            if not rows_file:
                continue
            entity, label = f"{db}__{slug(t['table'])}", f"{db}/{t['table']}"
            digest = lake.sha256_of(str(rows_file))
            if lake.loaded_sha(cur, SOURCE, entity) == digest:
                print(f"= {label}: không đổi, bỏ qua")
                continue
            cols, rows = read_rows(rows_file)
            if not rows:
                lake.log_ingest(cur, run_id, SOURCE, entity, label, digest, None, 0, "empty")
                continue
            table = lake.write_table(cur, SOURCE, entity, cols, rows, label, run_id, digest)
            ok = lake.reconcile_rows(cur, run_id, table, label, len(rows))
            lake.log_ingest(cur, run_id, SOURCE, entity, label, digest, None, len(rows), "loaded" if ok else "recon_failed")
            failed, loaded = failed + (not ok), loaded + 1
            print(f"{'+' if ok else '!'} {table}: {len(rows)} dòng, {len(cols)} cột")
    print(f"xong: {loaded} bảng nạp, {failed} bảng lệch")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
