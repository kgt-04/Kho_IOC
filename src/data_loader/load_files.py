#!/usr/bin/env python3
"""Nạp file CSV/XLSX của 1 nguồn ngoài vào raw.ext_<nguon>__<thuc_the> (schema-on-read: mọi cột là text).

  loader --source demo [--dir /data/samples/demo] [--purge]

Hợp đồng nguồn: /data/contracts/<nguon>.yml. File vi phạm hợp đồng bị TỪ CHỐI và bảng raw cũ được giữ nguyên.
Mỗi lần chạy ghi 1 dòng/thực thể vào raw.ext_load_log (cả khi bị từ chối).
"""
import argparse
import csv
import hashlib
import os
import sys

import openpyxl
import psycopg2
import psycopg2.extras
import yaml

from contract_validation import normalize_name, normalize_value, validate

DATA = os.environ.get("DATA_DIR", "/data")


def connect():
    return psycopg2.connect(host=os.environ.get("DWH_HOST", "localhost"), port=os.environ.get("DWH_PORT", "5432"),
                            dbname=os.environ.get("DWH_DB", "ioc_dwh"), user=os.environ.get("DWH_USER", "dwh"),
                            password=os.environ["DWH_PASSWORD"])


def read_table(path, sheet=None):
    """Trả (columns đã chuẩn hóa, rows) — mọi giá trị là str."""
    if path.lower().endswith(".csv"):
        with open(path, newline="", encoding="utf-8-sig") as f:
            data = list(csv.reader(f))
    else:
        wb = openpyxl.load_workbook(path, read_only=True, data_only=True)
        data = [list(r) for r in wb[sheet or wb.sheetnames[0]].iter_rows(values_only=True)]
    if not data:
        return [], []
    cols = [normalize_name(c) for c in data[0]]
    width = len(cols)
    rows = [[normalize_value(c) for c in (r + [None] * width)[:width]] for r in data[1:]
            if any(normalize_value(c) for c in r)]
    return cols, rows


def sha256(path):
    return hashlib.sha256(open(path, "rb").read()).hexdigest()


def ensure_log(cur):
    cur.execute("""create schema if not exists raw;
        create table if not exists raw.ext_load_log (
          id bigserial primary key, source text, entity text, file text, sha256 text, row_count int,
          status text, message text, loaded_at timestamptz default now())""")


def write_raw(cur, source, entity, fname, cols, rows):
    table = f'raw."ext_{source}__{entity}"'
    cur.execute(f"drop table if exists {table}")
    defs = ", ".join(f'"{c}" text' for c in cols)
    cur.execute(f'create table {table} ({defs}, _source_file text, _row_number int, _loaded_at timestamptz default now())')
    allcols = ", ".join(f'"{c}"' for c in cols) + ", _source_file, _row_number"
    psycopg2.extras.execute_values(cur, f"insert into {table} ({allcols}) values %s",
                                   [tuple(r) + (fname, i) for i, r in enumerate(rows, start=2)])


def load_source(source, directory):
    contract = yaml.safe_load(open(f"{DATA}/contracts/{source}.yml", encoding="utf-8"))
    failed = False
    with connect() as conn, conn.cursor() as cur:
        ensure_log(cur)
        conn.commit()
        for entity, spec in contract["entities"].items():
            path = os.path.join(directory, spec["file"])
            if not os.path.exists(path):
                msg = f"không thấy file {spec['file']} trong {directory}"
                errors = [msg]
                cols, rows = [], []
            else:
                cols, rows = read_table(path, spec.get("sheet"))
                errors = validate(entity, cols, rows, spec.get("required", {}), spec.get("optional", {}))
            digest = sha256(path) if os.path.exists(path) else None
            if errors:
                failed = True
                cur.execute("insert into raw.ext_load_log(source,entity,file,sha256,row_count,status,message) "
                            "values (%s,%s,%s,%s,%s,'rejected',%s)",
                            (source, entity, spec["file"], digest, len(rows), "\n".join(errors)))
                conn.commit()
                print(f"TỪ CHỐI  {entity:<8} {spec['file']}:\n  " + "\n  ".join(errors))
                continue
            write_raw(cur, source, entity, spec["file"], cols, rows)
            cur.execute("insert into raw.ext_load_log(source,entity,file,sha256,row_count,status) values (%s,%s,%s,%s,%s,'loaded')",
                        (source, entity, spec["file"], digest, len(rows)))
            conn.commit()
            print(f"ĐÃ NẠP   {entity:<8} {spec['file']}: {len(rows)} dòng -> raw.ext_{source}__{entity}")
    return not failed


def purge(source):
    with connect() as conn, conn.cursor() as cur:
        cur.execute("select table_name from information_schema.tables where table_schema='raw' and table_name like %s",
                    (f"ext\\_{source}\\_\\_%",))
        for (t,) in cur.fetchall():
            cur.execute(f'drop table raw."{t}"')
            print("đã xóa raw." + t)
        conn.commit()


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--source", required=True)
    ap.add_argument("--dir")
    ap.add_argument("--purge", action="store_true", help="xóa mọi bảng raw của nguồn này")
    a = ap.parse_args()
    if a.purge:
        purge(a.source)
        sys.exit(0)
    sys.exit(0 if load_source(a.source, a.dir or f"{DATA}/inbox/{a.source}") else 1)
