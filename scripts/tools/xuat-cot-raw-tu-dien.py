#!/usr/bin/env python3
"""Xuất danh sách cột THẬT của tầng raw (Trino information_schema) kèm mô tả lấy từ chú thích (COMMENT) của DB nguồn, cho từ điển dữ liệu.

  # 1) chú thích ở DB nguồn (máy chủ, PowerShell):
  docker exec ioc-laocai-pg18 psql -U postgres -d ioc_laocai -At -F "`t" -c "<SQL trong docs/10>" > raw-comments.tsv
  docker cp raw-comments.tsv ioc-airflow:/tmp/
  # 2) trong container:
  docker exec -e PYTHONPATH=/opt/loader -e DATA_DIR=/data ioc-airflow /opt/venv/bin/python /tmp/xuat-cot-raw-tu-dien.py --comments /tmp/raw-comments.tsv --out /tmp/raw-extra.json

TSV: schema, bảng, cột (rỗng nếu là chú thích bảng), kiểu, chú thích. Bảng raw tên `<schema>__<bảng>` (ký tự lạ -> `_`, chữ thường).
Chỉ ĐỌC (Trino information_schema + file). Không ghi lakehouse. Cột cá nhân đã bị bỏ khỏi raw nên không xuất hiện ở đây.
"""
import argparse
import csv
import json
import re
import sys

import lakehouse_writer as lake


def norm(s):
    return re.sub(r"[^a-z0-9]+", "_", str(s).strip().lower()).strip("_")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--comments", required=True)
    ap.add_argument("--out", required=True)
    a = ap.parse_args()
    col_desc, tbl_desc = {}, {}
    for row in csv.reader(open(a.comments, encoding="utf-8", newline=""), delimiter="\t"):
        if len(row) < 5:
            continue
        sch, tbl, col, _typ, com = row[:5]
        if not com.strip():
            continue
        key = f"{norm(sch)}__{norm(tbl)}"
        if col:
            col_desc[(key, norm(col))] = com.strip()
        else:
            tbl_desc[key] = com.strip()
    cur = lake.connect().cursor()
    rows = lake.q(cur, "select table_name, column_name, data_type from iceberg.information_schema.columns "
                       "where table_schema = 'raw' order by table_name, ordinal_position")
    out = {}
    for t, c, typ in rows:
        e = out.setdefault(f"raw.{t}", {"table_desc": tbl_desc.get(t, ""), "cols": []})
        e["cols"].append({"name": c, "type": typ, "desc": col_desc.get((t, norm(c)), "")})
    json.dump(out, open(a.out, "w", encoding="utf-8"), ensure_ascii=False)
    n_cols = sum(len(e["cols"]) for e in out.values())
    n_desc = sum(1 for e in out.values() for c in e["cols"] if c["desc"])
    print(f"{len(out)} bảng raw, {n_cols} cột, {n_desc} cột có mô tả từ chú thích DB nguồn, {sum(1 for e in out.values() if e['table_desc'])} bảng có mô tả")


if __name__ == "__main__":
    sys.exit(main())