#!/usr/bin/env python3
"""Gắn/gỡ Certification (Gold/Silver/Bronze) cho bảng theo kết quả test trong OpenMetadata. Idempotent.

Quy tắc (chỉ xét bảng schema mart_*, dwh, silver có ít nhất 1 test):
  - Còn bất kỳ test nào không phải Success (Failed/Aborted/Queued/chưa có kết quả) -> GỠ chứng nhận.
  - Tất cả test Success:
      mart_*  : Gold nếu có test đối chiếu mức bảng (assert_*: khớp nguồn/khóa duy nhất), không thì Silver
      dwh     : Silver
      silver  : Bronze
Chứng nhận do OM tự hết hạn sau 30 ngày (cấu hình assetCertificationSettings), chạy lại script sẽ gia hạn.
Chạy: python3 scripts/tools/om-certify-tables.py   (cuối chuỗi om-sync-all, sau ingest dbt)
"""
import importlib
import re
import sys
from collections import Counter, defaultdict

sys.dont_write_bytecode = True
om = importlib.import_module("om-api-client")


def level(table_fqn: str, has_table_test: bool) -> str:
    schema = table_fqn.split(".")[2]
    if schema.startswith("mart_"):
        return "Gold" if has_table_test else "Silver"
    return {"dwh": "Silver", "silver": "Bronze"}.get(schema, "")


def main():
    per = defaultdict(lambda: {"ok": True, "table_test": False, "n": 0})
    for t in om.listing("/dataQuality/testCases?fields=testCaseResult"):
        m = re.match(r"<#E::table::([^:]+(?:\.[^:]+)*)(::columns::.+)?>", t["entityLink"])
        s = per[m.group(1)]
        s["n"] += 1
        s["ok"] &= (t.get("testCaseResult") or {}).get("testCaseStatus") == "Success"
        s["table_test"] |= m.group(2) is None
    done = Counter()
    tables = [x for x in om.listing("/tables?fields=certification&database=ioc-trino.iceberg")
              if x["fullyQualifiedName"].split(".")[2] == "dwh" or x["fullyQualifiedName"].split(".")[2] == "silver"
              or x["fullyQualifiedName"].split(".")[2].startswith("mart_")]
    for t in tables:
        fqn = t["fullyQualifiedName"]
        s = per.get(fqn)
        want = level(fqn, s["table_test"]) if s and s["ok"] else ""
        cur = ((t.get("certification") or {}).get("tagLabel") or {}).get("tagFQN", "").removeprefix("Certification.")
        if want == cur:
            done["giữ nguyên"] += 1
            continue
        if want:
            op = [{"op": "add", "path": "/certification", "value": {"tagLabel": {
                "tagFQN": f"Certification.{want}", "source": "Classification", "labelType": "Manual", "state": "Confirmed"}}}]
        else:
            op = [{"op": "remove", "path": "/certification"}]
        om.call("PATCH", f"/tables/{t['id']}", op, content_type="application/json-patch+json")
        done[f"{cur or '-'} -> {want or 'gỡ'}"] += 1
    final = Counter(((t.get('certification') or {}).get('tagLabel') or {}).get('tagFQN', 'không') for t in
                    om.listing("/tables?fields=certification&database=ioc-trino.iceberg"))
    print("Thay đổi:", dict(done), "| Hiện có:", dict(final))


if __name__ == "__main__":
    main()
