#!/usr/bin/env python3
"""Ghi lại mọi cạnh lineage đi vào bảng lakehouse mà KHÔNG có trường pipeline (gỡ pipeline đã gắn trước đây: lineage của DAG
thành hình quạt 77-256 nút). Giữ nguyên sqlQuery, lineage cột, source (DbtLineage/Manual), mô tả. Ghi lại cũng làm chỉ mục
lineage nhận Domain/Data Product mới của tài sản (Domain View). Idempotent. Chạy SAU om-build-data-products.py.

  python3 scripts/tools/om-refresh-lineage-edges.py
"""
import importlib
import sys

sys.dont_write_bytecode = True
om = importlib.import_module("om-api-client")

TASK_SERVICE = "ioc-airflow-tac-vu."  # nút tác vụ riêng từng bảng (om-link-task-nodes.py): được giữ, mọi pipeline khác bị gỡ
KEEP = ("sqlQuery", "columnsLineage", "source", "description", "expression")


def main():
    done = stripped = 0
    for t in om.listing("/tables?database=ioc-trino.iceberg"):
        g = om.call("GET", f"/lineage/table/{t['id']}?upstreamDepth=1&downstreamDepth=0")
        nodes = {n["id"]: n for n in g.get("nodes", [])}
        for e in g.get("upstreamEdges", []):
            src, d = nodes.get(e["fromEntity"]), e.get("lineageDetails") or {}
            if not src:
                continue
            new = {k: d[k] for k in KEEP if k in d}
            pipe = d.get("pipeline") or {}
            if pipe.get("fullyQualifiedName", "").startswith(TASK_SERVICE):
                new["pipeline"] = {"id": pipe["id"], "type": "pipeline"}
                pipe = {}
            om.call("PUT", "/lineage", {"edge": {"fromEntity": {"id": src["id"], "type": src["type"]},
                                                 "toEntity": {"id": t["id"], "type": "table"}, "lineageDetails": new}})
            done += 1
            stripped += bool(pipe)
    print(f"Ghi lại {done} cạnh vào bảng lakehouse, gỡ pipeline khỏi {stripped} cạnh")


if __name__ == "__main__":
    main()
