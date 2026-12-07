#!/usr/bin/env python3
"""Gọn danh mục Postgres nguồn trong OpenMetadata: chỉ giữ bảng có cạnh lineage đi tới raw (kể cả _bieu/_cot và
bảng đại diện biểu phẳng); xóa cứng phần còn lại KHỎI OpenMetadata (không đụng dữ liệu thật) và ghi bộ lọc vào
infra/openmetadata/ingest-postgres.yaml để lần nạp sau không nạp lại. Mặc định chạy thử, thêm --apply để làm thật.

  python3 scripts/tools/om-trim-catalog.py [--apply]     (chạy SAU om-add-lineage.py)

Danh sách đã xóa ghi vào plans/reports/om-gon-danh-muc-da-xoa.txt. Idempotent. Cũng xóa schema audit_* trong Trino nếu còn.
"""
import importlib
import re
import sys
from collections import defaultdict
from pathlib import Path

sys.dont_write_bytecode = True
om = importlib.import_module("om-api-client")

ROOT = Path(__file__).resolve().parents[2]
DB = "ioc-laocai-nguon.ioc_laocai"
YAML = ROOT / "infra" / "openmetadata" / "ingest-postgres.yaml"
DELETED = ROOT / "plans" / "reports" / "om-gon-danh-muc-da-xoa.txt"


def classify():
    keep, drop = [], []
    for t in om.listing(f"/tables?database={DB}"):
        g = om.call("GET", f"/lineage/table/{t['id']}?upstreamDepth=0&downstreamDepth=1")
        (keep if g.get("downstreamEdges") else drop).append(t)
    return keep, drop


def filter_lines(keep):
    """Bộ lọc theo FQN (useFqnForFiltering): schema + bảng. Trong YAML ký tự $ phải viết $$ (string.Template)."""
    by_schema = defaultdict(list)
    for t in keep:
        schema, name = t["fullyQualifiedName"].split(".")[-2:]
        by_schema[schema].append(name)
    prefix = re.escape(DB)
    q = lambda rx: '"' + rx.replace("\\", "\\\\") + '$$"'  # nhân đôi \ cho chuỗi YAML nháy kép
    schemas = ", ".join(q(f"^{prefix}\\.{re.escape(s)}") for s in sorted(by_schema))
    tables = ", ".join(q(f"^{prefix}\\.{re.escape(s)}\\.({'|'.join(re.escape(n) for n in sorted(by_schema[s]))})")
                       for s in sorted(by_schema))
    return schemas, tables


def write_yaml(keep):
    schemas, tables = filter_lines(keep)
    lines = [x for x in YAML.read_text(encoding="utf-8").split("\n")
             if not re.match(r"\s+(useFqnForFiltering|includes):", x) and not re.match(r"\s+(schema|table)FilterPattern:", x)]
    at = next(i for i, x in enumerate(lines) if x.strip() == "type: DatabaseMetadata") + 1
    block = ["      useFqnForFiltering: true", "      schemaFilterPattern:", f"        includes: [{schemas}]",
             "      tableFilterPattern:", f"        includes: [{tables}]"]
    YAML.write_text("\n".join(lines[:at] + block + lines[at:]), encoding="utf-8")


def main():
    apply = "--apply" in sys.argv
    keep, drop = classify()
    print(f"Giữ {len(keep)} bảng nguồn, thừa {len(drop)}")
    if not apply:
        print("Chạy thử: thêm --apply để xóa và ghi bộ lọc.")
        return
    write_yaml(keep)
    DELETED.parent.mkdir(parents=True, exist_ok=True)
    DELETED.write_text("# Bảng nguồn đã xóa khỏi OpenMetadata (chỉ metadata; dữ liệu Postgres không đổi)\n"
                       + "\n".join(sorted(t["fullyQualifiedName"] for t in drop)) + "\n", encoding="utf-8")
    for t in drop:
        om.call("DELETE", f"/tables/{t['id']}?hardDelete=true&recursive=true")
    for s in om.listing("/databaseSchemas?database=ioc-trino.iceberg"):
        if s["name"].startswith("audit_"):
            om.call("DELETE", f"/databaseSchemas/{s['id']}?hardDelete=true&recursive=true")
            print("Xóa schema", s["fullyQualifiedName"])
    left = om.call("GET", f"/tables?database={DB}&limit=1")["paging"]["total"]
    print(f"Đã xóa {len(drop)}; còn {left} bảng nguồn")
    for s in om.listing(f"/databaseSchemas?database={DB}"):
        if om.call("GET", f"/tables?databaseSchema={s['fullyQualifiedName']}&limit=1")["paging"]["total"] == 0:
            om.call("DELETE", f"/databaseSchemas/{s['id']}?hardDelete=true&recursive=true")
            print("Xóa schema rỗng", s["name"])


if __name__ == "__main__":
    main()
