#!/usr/bin/env python3
"""Tầng 1 bản đồ nghiệp vụ: Domain nền tảng + 9 Data Product (7 lĩnh vực + nguồn + kho chung), gán tài sản và đặt
input/output port theo infra/openmetadata/data-products.yaml. Idempotent. Chạy SAU om-assign-domains.py và ingest superset.

  set -a; . ./.env; set +a; python3 scripts/tools/om-build-data-products.py
"""
import importlib
import json
import sys
import urllib.parse
from pathlib import Path

import yaml

sys.dont_write_bytecode = True
om = importlib.import_module("om-api-client")

ROOT = Path(__file__).resolve().parents[2]
CFG = yaml.safe_load((ROOT / "infra" / "openmetadata" / "data-products.yaml").read_text(encoding="utf-8"))
ICE, SRC_DB, UNUSED = "ioc-trino.iceberg", "ioc-laocai-nguon.ioc_laocai", "SuDungDuLieu.ChuaDungOTangSau"


def tables(schema, db=ICE):
    return om.listing(f"/tables?databaseSchema={db}.{schema}&fields=tags")


def ref(entity, kind="table"):
    return {"id": entity["id"], "type": kind}


def upstream(entity, kind, depth=1):
    g = om.call("GET", f"/lineage/{kind}/{entity['id']}?upstreamDepth={depth}&downstreamDepth=0")
    return [n for n in g.get("nodes", []) if n["id"] != entity["id"]]


def short(entities):
    names = sorted(e["fullyQualifiedName"].split(".", 3)[-1] if k == "table" else e.get("displayName") or e["name"] for k, e in entities)
    return ", ".join(names[:8]) + (f" ... (tổng {len(names)})" if len(names) > 8 else "") if names else "(không)"


def put_product(name, spec, domain, inputs, outputs, assets, consumes=()):
    """Cổng vào/ra: OM 2.1.1 không có inputPorts/outputPorts, nên ghi vào mô tả; quan hệ giữa các sản phẩm đặt bằng consumesFrom."""
    dag = spec.get("dag") or (name if name in CFG["products"] else None)
    text = spec["description"] + (f"\n\n**DAG Airflow phụ trách:** `{'mart_' + dag if name in CFG['products'] else dag}`" if dag else "") \
        + f"\n\n**Đầu vào (bảng cấp vào):** {short(inputs)}\n\n**Đầu ra (công bố):** {short(outputs)}"
    old = om.call("GET", f"/dataProducts/name/{name}?fields=owners", missing_ok=True) or {}
    prod = om.call("PUT", "/dataProducts", {"name": name, "displayName": spec["displayName"], "description": text,
                                            "domains": [domain], "owners": [{"id": o["id"], "type": o["type"]} for o in old.get("owners") or []]})
    if consumes:
        refs = [{"id": om.call("GET", f"/dataProducts/name/{c}")["id"], "type": "dataProduct"} for c in consumes]
        prod = om.call("PATCH", f"/dataProducts/{prod['id']}", [{"op": "add", "path": "/consumesFrom", "value": refs}],
                       "application/json-patch+json")
    q = urllib.parse.quote(json.dumps({"query": {"term": {"dataProducts.name.keyword": name}}}))
    body = {"assets": [ref(e, k) for k, e in assets]}
    for path in (f"/domains/{domain}/assets/add", f"/dataProducts/{name}/assets/add"):
        r = om.call("PUT", path, body)
        if r.get("numberOfRowsFailed"):
            raise SystemExit(f"{path} lỗi: {str(r)[:400]}")
    n = om.call("GET", f"/search/query?q=*&index=all&size=0&query_filter={q}")["hits"]["total"]["value"]
    print(f"{name:24} tài sản khai={len(assets):3} thấy trong tìm kiếm={n:3} consumesFrom(số)={len(prod.get('consumesFrom') or [])}")


def domain_product(key, spec):
    marts = tables(f"mart_{key}")
    checks = tables("dq") if key == "chat_luong_du_lieu" else []  # bảng dq thuộc lĩnh vực chất lượng (om-assign-domains.py)
    dash = om.call("GET", f"/dashboards/name/{om.dashboard_fqn(spec)}")
    # chart + dataset Superset nằm trên đường mart -> dataset -> chart -> dashboard
    extra = [(n["type"], n) for n in upstream(dash, "dashboard", 2) if n["type"] in ("dashboardDataModel", "chart")]
    ins = {}
    for m in marts + checks:
        for n in upstream(m, "table"):
            if n["type"] == "table" and n["fullyQualifiedName"].split(".")[-2] == "dwh":
                ins[n["id"]] = ("table", n)
    assets = [("table", m) for m in marts + checks] + [("dashboard", dash)] + extra
    put_product(key, spec, key, list(ins.values()), [("table", m) for m in marts] + [("dashboard", dash)], assets,
                [CFG["platform"]["warehouse_product"]["name"]])


def platform_products():
    p = CFG["platform"]
    d = p["domain"]
    om.call("PUT", "/domains", {"name": d["name"], "displayName": d["displayName"], "description": d["description"],
                                "domainType": "Source-aligned"})
    used_raw = [("table", t) for t in tables("raw") if not any(x["tagFQN"] == UNUSED for x in t.get("tags") or [])]
    sources = [("table", t) for t in om.listing(f"/tables?database={SRC_DB}")]
    topics = [("topic", t) for t in om.listing("/topics?service=ioc-redpanda")]
    put_product(p["source_product"]["name"], p["source_product"], d["name"], [], used_raw, sources + topics + used_raw)
    shared = [("table", t) for s in ("silver", "dwh") for t in tables(s)]
    outs = [e for e in shared if e[1]["fullyQualifiedName"].split(".")[-2] == "dwh"]
    put_product(p["warehouse_product"]["name"], p["warehouse_product"], d["name"], used_raw, outs, shared, [p["source_product"]["name"]])


def main():
    platform_products()
    for key, spec in CFG["products"].items():
        domain_product(key, spec)


if __name__ == "__main__":
    main()
