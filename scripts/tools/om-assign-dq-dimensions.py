#!/usr/bin/env python3
"""Gán Dimension (chiều chất lượng) cho test dbt trong OpenMetadata. Idempotent.

Connector dbt không đọc meta.dimension. OM 2.1.1 chỉ lưu chiều ở TestDefinition (dùng chung theo loại test),
nên: test chung (not_null, unique, accepted_values, relationships) gán theo loại; test singular
(assert_*) mỗi cái có TestDefinition riêng, đọc chiều từ meta.dimension trong file .sql của dbt.
Chạy SAU `om-ingest.sh dbt` (ingest có thể làm mất chiều). Chạy:
  python3 scripts/tools/om-assign-dq-dimensions.py
"""
import importlib
import re
import sys
from collections import Counter
from pathlib import Path

sys.dont_write_bytecode = True
om = importlib.import_module("om-api-client")

TESTS = Path(__file__).resolve().parents[2] / "src/dbt_lakehouse/tests"
# Test chung: theo loại (khớp meta.dimension trong _schema_*.yml: not_null=completeness, unique=uniqueness, accepted_values=validity)
GENERIC = {"not_null": "Completeness", "unique": "Uniqueness", "accepted_values": "Validity", "relationships": "Integrity"}
DEFAULT_SINGULAR = "Validity"  # test không khai meta.dimension (assert_no_pii_columns: quy tắc về nội dung cột)
NAMES = {"completeness": "Completeness", "uniqueness": "Uniqueness", "validity": "Validity", "consistency": "Consistency",
         "accuracy": "Accuracy", "integrity": "Integrity", "sql": "SQL"}


def singular_dims() -> dict[str, str]:
    out = {}
    for f in TESTS.rglob("*.sql"):
        m = re.search(r"'dimension':\s*'(\w+)'", f.read_text(encoding="utf-8"))
        out[f.stem] = NAMES.get(m.group(1).lower(), DEFAULT_SINGULAR) if m else DEFAULT_SINGULAR
    return out


def main():
    want = {**singular_dims(), **GENERIC}
    changed = skipped = 0
    for d in om.listing("/dataQuality/testDefinitions"):
        # Test singular được OM đặt tên `<tên_file>_table`
        key = d["name"].removesuffix("_table") if d["entityType"] == "TABLE" else d["name"]
        if d.get("provider") != "user" or key not in want:
            continue
        dim = want[key]
        if d.get("dataQualityDimension") == dim:
            continue
        om.call("PATCH", f"/dataQuality/testDefinitions/{d['id']}",
                [{"op": "add", "path": "/dataQualityDimension", "value": dim}],
                content_type="application/json-patch+json")
        changed += 1
    cases = om.listing("/dataQuality/testCases?fields=testDefinition")
    defs = {d["name"]: d.get("dataQualityDimension") for d in om.listing("/dataQuality/testDefinitions")}
    by_dim = Counter(defs.get(c["testDefinition"]["name"]) or "No Dimension" for c in cases)
    print(f"Đã đổi {changed} định nghĩa test. {len(cases)} test theo chiều:", dict(by_dim))
    if "No Dimension" in by_dim:
        sys.exit("Còn test chưa có chiều (test mới chưa có meta.dimension?).")


if __name__ == "__main__":
    main()
