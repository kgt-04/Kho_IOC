#!/usr/bin/env python3
"""Tiến trình nạp THỬ cho run_testcdc.py: đọc từng đường dẫn thư mục CSDL từ stdin, nạp mỗi bảng vào iceberg.testcdc,
đối chiếu số dòng rồi XÓA bảng ngay (không giữ dữ liệu). In 1 dòng JSON kết quả cho mỗi CSDL.

Đọc file theo luồng (không giữ cả bảng trong RAM) và chia lô theo độ dài câu lệnh (Trino giới hạn ~1 triệu ký tự).
Cố ý KHÔNG ghi gov.ingest_log / recon_result: hàng chục nghìn lần ghi sẽ làm phình metadata Iceberg.
"""
import gzip
import json
import sys
from pathlib import Path

import lakehouse_writer as lake
from crawl_names import raw_table, slug

MAX_CHARS, MAX_ROWS = 600_000, 1000


def lines(path):
    with gzip.open(path, "rt", encoding="utf-8") as f:
        for line in f:
            if line.strip():
                yield json.loads(line)


def value(v):
    return None if v is None else json.dumps(v, ensure_ascii=False) if isinstance(v, (dict, list, bool)) else str(v)


def load_table(cur, path, table, keep=False, append=False, scan=None) -> tuple[int, int]:
    """Trả (số dòng trong file, số dòng trong bảng). keep=False: bảng bị xóa trước khi trả về, kể cả khi lỗi."""
    keys = list(dict.fromkeys(k for row in lines(path) for k in row))
    if not keys:
        return 0, 0
    cols, seen = [], set()
    for k in keys:
        name = base = slug(k)[:100]
        n = 1
        while name in seen:
            n += 1
            name = f"{base}_{n}"
        seen.add(name)
        cols.append(name)
    try:
        if not append:   # append=True: bảng cùng tên (khác hoa/thường) trong cùng CSDL được nối thêm, không ghi đè
            lake.q(cur, f"create or replace table {table} (" + ", ".join(f'"{c}" varchar' for c in cols) + ")")
        else:   # bảng nối thêm có thể có cột mà bảng đầu không có: thêm cột trước khi insert
            have = {r[0] for r in lake.q(cur, f"describe {table}")}
            for c in cols:
                if c not in have:
                    lake.q(cur, f'alter table {table} add column "{c}" varchar')
        names = "(" + ", ".join(f'"{c}"' for c in cols) + ")"
        batch, size, total = [], 0, 0
        for row in lines(path):
            if scan:   # quét nội dung tìm dữ liệu cá nhân (chỉ đếm, không giữ giá trị)
                for k, name in zip(keys, cols):
                    scan.add(name, row.get(k))
            item = "(" + ", ".join(lake.lit(value(row.get(k))) for k in keys) + ")"
            if batch and (size + len(item) > MAX_CHARS or len(batch) >= MAX_ROWS):
                lake.q(cur, f"insert into {table} {names} values " + ", ".join(batch))
                batch, size = [], 0
            batch.append(item)
            size += len(item)
            total += 1
        if batch:
            lake.q(cur, f"insert into {table} {names} values " + ", ".join(batch))
        return total, (total if append else lake.q(cur, f"select count(*) from {table}")[0][0])
    finally:
        if not keep:
            lake.q(cur, f"drop table if exists {table}")


def load_db(cur, folder: Path) -> dict:
    out = {"tables": 0, "rows_file": 0, "rows_loaded": 0, "columns_failed": [], "errors": []}
    for i, path in enumerate(sorted(folder.glob("tables/*/rows.jsonl.gz"))):
        try:
            in_file, loaded = load_table(cur, path, f"iceberg.testcdc.t_{slug(folder.name)[:36]}_{i}")
            out["tables"] += 1
            out["rows_file"] += in_file
            out["rows_loaded"] += loaded
        except Exception as e:  # noqa: BLE001 - ghi lỗi bảng này, làm bảng tiếp
            out["errors"].append(f"{path.parent.name}: {type(e).__name__}: {str(e)[:160]}")
    return out


def main():
    cur = lake.connect().cursor()
    lake.q(cur, "create schema if not exists iceberg.testcdc")
    for line in sys.stdin:
        folder = Path(line.strip())
        try:
            result = load_db(cur, folder)
        except Exception as e:  # noqa: BLE001
            result = {"errors": [f"{type(e).__name__}: {str(e)[:200]}"]}
        print("KQ " + json.dumps(result, ensure_ascii=False), flush=True)


if __name__ == "__main__":
    main()
