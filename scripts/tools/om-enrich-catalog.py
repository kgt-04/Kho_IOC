#!/usr/bin/env python3
"""Làm giàu danh mục OpenMetadata (tầng 2): mô tả tiếng Việt bảng/cột, Glossary, chủ sở hữu tạm, nhãn dữ liệu cá nhân.
Dữ liệu ở infra/openmetadata/catalog-descriptions.yaml. Idempotent; CHỈ ghi vào chỗ đang trống, không đè mô tả/chủ sở hữu
đã sửa tay trên giao diện (thêm --force để ghi đè mô tả). Nhãn PII lấy từ sổ dbt seed gov/pii_register.csv.

  python3 scripts/tools/om-enrich-catalog.py [--force]      (chạy sau om-build-data-products.py)
"""
import csv
import importlib
import sys
from pathlib import Path

import yaml

sys.dont_write_bytecode = True
om = importlib.import_module("om-api-client")

ROOT = Path(__file__).resolve().parents[2]
CFG = yaml.safe_load((ROOT / "infra" / "openmetadata" / "catalog-descriptions.yaml").read_text(encoding="utf-8"))
PII_CSV = ROOT / "src" / "dbt_lakehouse" / "seeds" / "gov" / "pii_register.csv"
ICE, FORCE, PII_TAG = "ioc-trino.iceberg", "--force" in sys.argv, "PII.Sensitive"
GLOSS = CFG["glossary"]["name"]
n = {"mô tả bảng": 0, "mô tả cột": 0, "owner": 0, "thuật ngữ": 0, "PII bảng": 0, "PII cột": 0, "mô tả pipeline": 0}
MARK = "**Bảng do DAG này sinh ra"


def patch(kind, entity, ops):
    om.call("PATCH", f"/{kind}/{entity['id']}", ops, "application/json-patch+json")


def tag_ref(fqn, source):
    return {"tagFQN": fqn, "source": source, "labelType": "Manual", "state": "Confirmed"}


def dag_of(schema):
    """DAG Airflow phụ trách schema (ghi vào mô tả; KHÔNG gắn pipeline lên cạnh lineage vì sẽ thành hình quạt)."""
    if schema in ("silver", "dwh"):
        return "core_silver_dwh"
    return "mart_chat_luong_du_lieu" if schema == "dq" else schema if schema.startswith("mart_") else None


def describe_pipelines(by_schema):
    """Mô tả pipeline entity ioc-airflow.<dag>: liệt kê bảng nó sinh ra (bảng chữ, không lineage)."""
    owned = {"core_silver_dwh": by_schema["silver"] + by_schema["dwh"]}
    for schema, names in by_schema.items():
        if schema.startswith("mart_"):
            owned[schema] = names + (by_schema["dq"] if schema == "mart_chat_luong_du_lieu" else [])
    raw = by_schema["raw"]
    for p in om.listing("/pipelines?service=ioc-airflow"):
        name = p["name"]
        if name.startswith("ingest_raw_"):
            key = name.removeprefix("ingest_raw_")
            owned[name] = [t for t in raw if t.startswith(("bieu__", "bieu_so_lieu__") if key == "bieu_phang" else (key + "__",))]
        if owned.get(name):
            head = (p.get("description") or "").split(MARK)[0].rstrip()
            text = f"{head}\n\n{MARK} ({len(owned[name])}):** " + ", ".join(f"`{t}`" for t in sorted(owned[name]))
            if text != p.get("description"):
                patch("pipelines", p, [{"op": "add", "path": "/description", "value": text}])
                n["mô tả pipeline"] += 1


def setup_team():
    t = CFG["owner_team"]
    team = om.call("PUT", "/teams", {"name": t["name"], "displayName": t["displayName"], "description": t["description"],
                                     "teamType": "Group"})
    return {"id": team["id"], "type": "team"}


def setup_glossary():
    g = CFG["glossary"]
    om.call("PUT", "/glossaries", {"name": g["name"], "displayName": g["displayName"], "description": g["description"]})
    terms = {}
    for t in g["terms"]:
        om.call("PUT", "/glossaryTerms", {"glossary": GLOSS, "name": t["name"], "displayName": t["displayName"],
                                          "description": t["description"]})
        for key in t.get("tables") or []:
            terms.setdefault(key, []).append(f"{GLOSS}.{t['name']}")
    return terms


def pii_sources():
    """Bảng raw nguồn có cột nhạy cảm trong sổ PII + cột cần gắn nhãn: {fqn bảng raw: {cột}}."""
    out = {}
    for r in csv.DictReader(PII_CSV.open(encoding="utf-8")):
        src = r["bang_nguon"]
        if "." in src and " " not in src:
            schema, table = src.lower().split(".")
            out.setdefault(f"raw.{schema}__{table}", set()).add(r["cot"].lower())
    return out


def downstream_tables(table, seen):
    g = om.call("GET", f"/lineage/table/{table['id']}?upstreamDepth=0&downstreamDepth=3")
    for x in g.get("nodes", []):
        schema = x["fullyQualifiedName"].split(".")[-2]
        if x["type"] == "table" and schema in ("silver", "dwh") and x["id"] != table["id"]:
            seen[x["fullyQualifiedName"].removeprefix(ICE + ".")] = x["id"]


def main():
    owner, terms = setup_team(), setup_glossary()
    pii_cols = pii_sources()
    sensitive = {}
    for key in pii_cols:
        t = om.call("GET", f"/tables/name/{ICE}.{key}", missing_ok=True)
        if t:
            sensitive[key] = t["id"]
            downstream_tables(t, sensitive)
    all_tables = om.listing(f"/tables?database={ICE}&fields=columns,owners,tags")
    by_schema = {}
    for t in all_tables:
        sch, nm = t["fullyQualifiedName"].removeprefix(ICE + ".").split(".")
        by_schema.setdefault(sch, []).append(nm)
    for table in all_tables:
        key = table["fullyQualifiedName"].removeprefix(ICE + ".")
        schema = key.split(".")[0]
        ops = []
        if schema != "raw":
            desc = CFG["tables"].get(key)
            dag = dag_of(schema)
            target = desc + (f"\n\nDAG Airflow phụ trách: `{dag}`." if dag and desc else "") if desc else None
            cur = table.get("description") or ""
            if target and cur != target and (FORCE or not cur or cur.startswith(desc)):
                ops.append({"op": "add" if not cur else "replace", "path": "/description", "value": target})
                n["mô tả bảng"] += 1
            for i, c in enumerate(table["columns"]):
                text = (CFG["columns"].get(key) or {}).get(c["name"])
                if text and (FORCE or not c.get("description")):
                    ops.append({"op": "add" if not c.get("description") else "replace", "path": f"/columns/{i}/description", "value": text})
                    n["mô tả cột"] += 1
            if not table.get("owners"):
                ops.append({"op": "add", "path": "/owners", "value": [owner]})
                n["owner"] += 1
        for i, c in enumerate(table["columns"]):
            if c["name"].lower() in pii_cols.get(key, ()) and not any(t["tagFQN"] == PII_TAG for t in c.get("tags") or []):
                ops.append({"op": "add", "path": f"/columns/{i}/tags/-" if c.get("tags") else f"/columns/{i}/tags",
                            "value": tag_ref(PII_TAG, "Classification") if c.get("tags") else [tag_ref(PII_TAG, "Classification")]})
                n["PII cột"] += 1
        if ops:
            patch("tables", table, ops)
        want = [(f, "Glossary") for f in terms.get(key, [])] + ([(PII_TAG, "Classification")] if key in sensitive else [])
        have = {t["tagFQN"] for t in table.get("tags") or []}
        for fqn, source in want:
            if fqn not in have:
                patch("tables", table, [{"op": "add", "path": "/tags/-", "value": tag_ref(fqn, source)}] if table.get("tags") or have
                      else [{"op": "add", "path": "/tags", "value": [tag_ref(fqn, source)]}])
                have.add(fqn)
                n["thuật ngữ" if source == "Glossary" else "PII bảng"] += 1
    describe_pipelines({k: v for k, v in by_schema.items()} | {k: by_schema.get(k, []) for k in ("silver", "dwh", "dq", "raw")})
    for kind in ("dataProducts", "domains"):
        for e in om.listing(f"/{kind}?fields=owners"):
            if not e.get("owners"):
                patch(kind, e, [{"op": "add", "path": "/owners", "value": [owner]}])
                n["owner"] += 1
    print("Đã ghi:", ", ".join(f"{k}={v}" for k, v in n.items()))
    print(f"Bảng nhạy cảm (theo sổ PII): {sorted(sensitive)}")


if __name__ == "__main__":
    main()
