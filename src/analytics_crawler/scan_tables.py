#!/usr/bin/env python3
"""Quét danh sách bảng (tên, số dòng, dung lượng, kiểu) của các CSDL có dữ liệu trong scan.jsonl. CHỈ ĐỌC, không tải dòng dữ liệu.
Ghi data/crawl/tables.jsonl (mỗi dòng = 1 bảng); chạy lại thì bỏ qua CSDL đã quét.   python scan_tables.py [--limit N]
"""
import json
import sys
from concurrent.futures import ThreadPoolExecutor

import config
from client import ApiClient, AuthError

SCAN, OUT = config.DATA_DIR / "scan.jsonl", config.DATA_DIR / "tables.jsonl"
BODY = {"keywords": None, "sorts": [], "active": None, "dataType": None}


def main():
    dbs = [r for r in map(json.loads, SCAN.read_text(encoding="utf-8").splitlines()) if r.get("records", 0) > 0]
    done = {json.loads(x)["db_id"] for x in OUT.read_text(encoding="utf-8").splitlines()} if OUT.exists() else set()
    todo = [d for d in dbs if d["id"] not in done][:int(sys.argv[sys.argv.index("--limit") + 1]) if "--limit" in sys.argv else None]
    print(f"cần quét bảng của {len(todo)} CSDL", flush=True)
    client, out = ApiClient(), OUT.open("a", encoding="utf-8")

    def one(d):
        try:
            tables = list(client.paged("tables", {"db_id": d["id"]}, BODY))
        except AuthError:
            raise
        except Exception as e:  # noqa: BLE001
            out.write(json.dumps({"db_id": d["id"], "db": d["name"], "error": str(e)[:100]}, ensure_ascii=False) + "\n")
            return
        for t in tables:
            out.write(json.dumps({"db_id": d["id"], "db": d["name"], "table": t["tableName"], "rows": t.get("totalRecords"),
                                  "bytes": t.get("tableSizeBytes"), "type": t.get("dataType")}, ensure_ascii=False) + "\n")
        out.flush()

    try:
        with ThreadPoolExecutor(config.CONCURRENCY) as pool:
            for i, _ in enumerate(pool.map(one, todo), 1):
                if i % 500 == 0:
                    print(f"  {i}/{len(todo)}", flush=True)
    except AuthError:
        print("401: token hết hạn")
        return 1
    print("xong")


if __name__ == "__main__":
    sys.exit(main() or 0)
