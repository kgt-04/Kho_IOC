#!/usr/bin/env python3
"""Lấy cấu trúc cột của 1 bảng đại diện cho mỗi tên bảng (đại diện = bản nhiều dòng nhất). CHỈ ĐỌC, không tải dòng dữ liệu.
Cần tables.jsonl (scan_tables.py). Ghi data/crawl/schemas.jsonl; chạy lại thì bỏ qua tên đã có.
"""
import json
import sys

import config
from client import ApiClient

TABLES, OUT = config.DATA_DIR / "tables.jsonl", config.DATA_DIR / "schemas.jsonl"


def main():
    best = {}
    for r in map(json.loads, TABLES.read_text(encoding="utf-8").splitlines()):
        if "table" in r and (r["table"] not in best or (r["rows"] or 0) > (best[r["table"]]["rows"] or 0)):
            best[r["table"]] = r
    done = {json.loads(x)["table"] for x in OUT.read_text(encoding="utf-8").splitlines()} if OUT.exists() else set()
    client = ApiClient()
    with OUT.open("a", encoding="utf-8") as out:
        for name, r in best.items():
            if name in done:
                continue
            try:
                cols = [[c.get("name"), c.get("dataType"), bool(c.get("primaryKey"))]
                        for c in client.paged("table_schema", {"db_id": r["db_id"], "table": name}, {})]
                rec = {"table": name, "db": r["db"], "columns": cols}
            except Exception as e:  # noqa: BLE001
                rec = {"table": name, "db": r["db"], "error": f"{type(e).__name__}"}
            out.write(json.dumps(rec, ensure_ascii=False) + "\n")
            out.flush()
    print("xong", len(best))


if __name__ == "__main__":
    sys.exit(main())
