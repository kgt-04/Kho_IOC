#!/usr/bin/env python3
"""Lineage MỨC CỘT cho OpenMetadata: cột nào của bảng trên sinh ra cột nào của bảng dưới. Idempotent.

  python3 scripts/tools/om-column-lineage.py [--only <tên model>] [--dry-run]

Nguồn: SQL đã biên dịch của dbt (src/dbt_lakehouse/target/manifest.json — chạy `dbt compile` hoặc `dbt docs generate` trước) +
cột thật của bảng trong OM. Dùng sqlglot truy từng cột đích về cột gốc (kể cả qua CTE, join, alias, select *).
Connector dbt của OM chỉ tự phân tích được một phần câu SQL (khoảng 12% cạnh có cột); script này bổ sung phần còn lại.
Chỉ THÊM/CẬP NHẬT `columnsLineage`; mô tả, tên DAG, nguồn của cạnh được giữ nguyên.
Thêm cạnh cột bảng mart -> dataset Superset (cột trùng tên) để xem từ chart ngược về cột của mart.
Chạy SAU om-ingest.sh dbt/superset và om-refresh-lineage-edges.py (các bước đó có thể ghi đè cạnh).
"""
import importlib
import json
import subprocess
import sys
from pathlib import Path

import sqlglot
from sqlglot import exp
from sqlglot.lineage import lineage

sys.dont_write_bytecode = True
om = importlib.import_module("om-api-client")
ROOT = Path(__file__).resolve().parents[2]
SVC = "ioc-trino.iceberg"
PG = "ioc-laocai-nguon.ioc_laocai"   # service/database Postgres nguồn trong OM (catalog Trino: src_ioc)
LAYERS =("raw", "silver", "dwh", "dq")  # + mọi schema mart_*
arg = lambda n, d=None: sys.argv[sys.argv.index(n) + 1] if n in sys.argv else d
DRY = "--dry-run" in sys.argv
ONLY = arg("--only")


def is_target(schema: str) -> bool:
    return schema in LAYERS or schema.startswith("mart_")


def leaves(node):
    """Các nút lá (cột của bảng gốc) của cây lineage sqlglot."""
    out = []
    for n in node.walk():
        if n.downstream:
            continue
        table = n.source if isinstance(n.source, exp.Table) else n.expression if isinstance(n.expression, exp.Table) else None
        if table is not None and table.name:
            out.append((table.catalog, table.db, table.name, n.name.split(".")[-1].strip('"')))   # SQL raw đặt cột trong "..." nên phải bỏ nháy mới khớp tên cột OM
    return out


def edge_details(src_id, dst_id):
    old = om.call("GET", f"/lineage/getLineageEdge/{src_id}/{dst_id}", missing_ok=True)
    d = (old or {}).get("edge", old or {})
    return old is not None, (d.get("lineageDetails", d) or {})


def put_edge(src, dst, src_type, dst_type, cols, stats, note):
    exists, d = edge_details(src["id"], dst["id"])
    have = {(tuple(c.get("fromColumns", [])), c.get("toColumn")) for c in d.get("columnsLineage", [])}
    want = {(tuple(c["fromColumns"]), c["toColumn"]) for c in cols}
    if exists and want <= have:
        stats["giữ nguyên"] += 1
        return
    merged = {(tuple(c.get("fromColumns", [])), c.get("toColumn")): c for c in d.get("columnsLineage", [])}
    for c in cols:
        merged[(tuple(c["fromColumns"]), c["toColumn"])] = c
    new = {k: v for k, v in d.items() if k in ("description", "pipeline", "sqlQuery", "source")}
    new.setdefault("source", "DbtLineage" if src_type == "table" and dst_type == "table" else "DashboardLineage")
    if not exists and "description" not in new:
        new["description"] = note
    new["columnsLineage"] = list(merged.values())
    stats["cập nhật" if exists else "mới"] += 1
    if not DRY:
        om.call("PUT", "/lineage", {"edge": {"fromEntity": {"id": src["id"], "type": src_type},
                                             "toEntity": {"id": dst["id"], "type": dst_type}, "lineageDetails": new}})


def load_manifest():
    """Manifest có SQL biên dịch. `dbt test`/`parse` ghi đè manifest và làm mất compiled_code -> tự chạy `dbt compile` rồi đọc lại."""
    path = ROOT / "src/dbt_lakehouse/target/manifest.json"

    def read():
        return json.loads(path.read_text(encoding="utf-8")) if path.exists() else {"nodes": {}}

    m = read()
    if not any(n.get("compiled_code") for n in m["nodes"].values() if n.get("resource_type") == "model"):   # test cũng có compiled_code
        print("manifest chưa có SQL biên dịch -> chạy dbt compile trong ioc-airflow ...", flush=True)
        subprocess.run(["docker", "exec", "-w", "/opt/dbt", "-e", "DBT_PROFILES_DIR=/opt/dbt", "ioc-airflow",
                        "/opt/venv/bin/dbt", "compile", "--quiet"], check=False, capture_output=True)
        m = read()
    return m


def main():
    manifest = load_manifest()
    tables = {t["fullyQualifiedName"].lower(): t for t in om.listing(f"/tables?database={SVC}&fields=columns")}
    tables.update({t["fullyQualifiedName"].lower(): t for t in om.listing(f"/tables?database={PG}&fields=columns")})  # Postgres nguồn
    schema = {}
    for fqn, t in tables.items():
        parts = fqn.split(".", 3)
        if len(parts) == 4:
            catalog = "iceberg" if fqn.startswith(SVC.lower() + ".") else "src_ioc"   # tên catalog trong SQL dbt
            schema.setdefault(catalog, {}).setdefault(parts[2], {})[parts[3]] = {c["name"].lower(): "VARCHAR" for c in t.get("columns", [])}
    stats = {"tables": {"giữ nguyên": 0, "cập nhật": 0, "mới": 0}, "dataset": {"giữ nguyên": 0, "cập nhật": 0, "mới": 0}}
    failed, done_cols, models = [], 0, 0
    for node in manifest["nodes"].values():
        if node["resource_type"] != "model" or not node.get("compiled_code") or not is_target(node["schema"]):
            continue
        if ONLY and node["name"] != ONLY:
            continue
        tgt = tables.get(f"{SVC}.{node['schema']}.{node['alias'] or node['name']}".lower())
        if not tgt:
            continue
        try:
            sql = sqlglot.parse_one(node["compiled_code"], read="trino")
        except Exception as e:  # noqa: BLE001
            failed.append((node["name"], f"parse: {str(e)[:80]}"))
            continue
        by_src = {}
        for col in tgt.get("columns", []):
            cname = col["name"].lower()
            try:
                root = lineage(cname, sql.copy(), schema=schema, dialect="trino")
            except Exception:  # noqa: BLE001   cột không truy được (biểu thức động...) thì bỏ qua cột đó
                continue
            for cat, db, table, scol in leaves(root):
                key = f"{PG}.{db}.{table}".lower() if (cat or "").lower() == "src_ioc" else f"{SVC}.{db}.{table}".lower()
                by_src.setdefault(key, set()).add((scol.lower(), cname, col["fullyQualifiedName"]))
        models += 1
        for key, pairs in by_src.items():
            src = tables.get(key)
            if not src or src["id"] == tgt["id"]:
                continue
            scols = {c["name"].lower(): c["fullyQualifiedName"] for c in src.get("columns", [])}
            cols = [{"fromColumns": [scols[s]], "toColumn": tf} for s, _, tf in sorted(pairs) if s in scols]
            if cols:
                done_cols += len(cols)
                put_edge(src, tgt, "table", "table", cols, stats["tables"], "Quan hệ cột sinh từ SQL của model dbt.")
    # bảng mart -> dataset Superset: cột trùng tên
    for dm in om.listing("/dashboard/datamodels?service=ioc-superset&fields=columns"):
        dcols = {c["name"].lower(): c["fullyQualifiedName"] for c in dm.get("columns", [])}
        g = om.call("GET", f"/lineage/dashboardDataModel/{dm['id']}?upstreamDepth=1&downstreamDepth=0")
        nodes = {n["id"]: n for n in g.get("nodes", [])}
        for e in g.get("upstreamEdges", []):
            if e["toEntity"] != dm["id"] or nodes.get(e["fromEntity"], {}).get("type") != "table":
                continue
            t = tables.get(nodes[e["fromEntity"]]["fullyQualifiedName"].lower())
            if not t:
                continue
            scols = {c["name"].lower(): c["fullyQualifiedName"] for c in t.get("columns", [])}
            cols = [{"fromColumns": [scols[k]], "toColumn": v} for k, v in dcols.items() if k in scols]
            if cols:
                put_edge(t, dm, "table", "dashboardDataModel", cols, stats["dataset"], "Cột dataset Superset lấy từ cột bảng mart.")
    print(f"model xử lý: {models}; cặp cột: {done_cols}; bảng→bảng: {stats['tables']}; mart→dataset: {stats['dataset']}"
          + (" (DRY RUN)" if DRY else ""))
    if failed:
        print("không phân tích được:", failed[:10])


if __name__ == "__main__":
    main()
