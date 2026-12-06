#!/usr/bin/env python3
"""Cấp / liệt kê / thu hồi mã kích hoạt của cổng nhận file.

  ingest-token.py create --source demo --unit "Đơn vị A"
  ingest-token.py list
  ingest-token.py revoke <id>
"""
import argparse
import os
import sys

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
os.environ.setdefault("DATA_DIR", os.path.join(REPO, "data"))
sys.path.insert(0, os.path.join(REPO, "src", "ingest_api"))
sys.dont_write_bytecode = True

import file_store as store  # noqa: E402
import token_store  # noqa: E402


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    c = sub.add_parser("create")
    c.add_argument("--source", required=True)
    c.add_argument("--unit", required=True)
    sub.add_parser("list")
    sub.add_parser("revoke").add_argument("id")
    a = ap.parse_args()
    if a.cmd == "create":
        if not store.contract_files(a.source):
            sys.exit(f"Không có hợp đồng data/contracts/{a.source}.yml (hoặc hợp đồng không khai file)")
        token_id, token = token_store.create(a.source, a.unit)
        store.log(source=a.source, token_id=token_id, status="token_created", reason=a.unit)
        print(f"id: {token_id}\nmã kích hoạt (chỉ hiện MỘT LẦN, hãy lưu ngay): {token}")
    elif a.cmd == "list":
        for token_id, r in token_store.load().items():
            state = f"thu hồi {r['revoked']}" if r["revoked"] else "hiệu lực"
            print(f"{token_id}  {r['source']:<12} {r['unit']:<30} tạo {r['created']}  {state}")
    else:
        if not token_store.revoke(a.id):
            sys.exit("Không có mã id này")
        store.log(source=token_store.load()[a.id]["source"], token_id=a.id, status="token_revoked")
        print(f"Đã thu hồi {a.id}")


if __name__ == "__main__":
    main()
