#!/usr/bin/env python3
"""Điền mô tả cho MỌI thực thể OpenMetadata còn trống: database, schema, topic, container, API collection, dashboard, chart, bảng, cột.
Nội dung ở infra/openmetadata/fill-descriptions.yaml (+ chart lấy từ API Superset). Idempotent; CHỈ ghi vào chỗ ĐANG TRỐNG,
không đè chữ đã sửa tay. Cột: tra theo tên chính xác, rồi theo mẫu tên (_id, _at_utc...), cuối cùng mô tả chung theo kiểu dữ liệu.

  set -a; . ./.env; set +a; python3 scripts/tools/om-fill-descriptions.py
"""
import importlib
import json
import os
import re
import sys
import urllib.request
from pathlib import Path

import yaml

sys.dont_write_bytecode = True
om = importlib.import_module("om-api-client")
ROOT = Path(__file__).resolve().parents[2]
CFG = yaml.safe_load((ROOT / "infra" / "openmetadata" / "fill-descriptions.yaml").read_text(encoding="utf-8"))
done: dict[str, int] = {}


def empty(e):
    return not (e.get("description") or "").strip()


def entities(path, fields=""):
    out, after = [], None
    while True:
        r = om.call("GET", f"{path}?limit=100" + (f"&fields={fields}" if fields else "") + (f"&after={after}" if after else ""))
        out += r["data"]
        after = r.get("paging", {}).get("after")
        if not after:
            return out


def fill(kind, label, entity, text):
    if text and empty(entity):
        om.call("PATCH", f"/{kind}/{entity['id']}", [{"op": "add", "path": "/description", "value": text}], "application/json-patch+json")
        done[label] = done.get(label, 0) + 1


def superset_chart_texts():
    """id chart -> mô tả, lấy từ API Superset (loại biểu đồ, dashboard chứa nó, bảng nguồn). Lỗi/không có mật khẩu thì bỏ qua."""
    pw, port = os.environ.get("SUPERSET_ADMIN_PASSWORD"), os.environ.get("SUPERSET_PORT", "8088")
    if not pw:
        return {}
    base = f"http://localhost:{port}/api/v1"

    def call(path, body=None, token=None):
        req = urllib.request.Request(base + path, data=json.dumps(body).encode() if body else None,
                                     headers={"Content-Type": "application/json", **({"Authorization": f"Bearer {token}"} if token else {})})
        return json.load(urllib.request.urlopen(req, timeout=30))

    try:
        tok = call("/security/login", {"username": "admin", "password": pw, "provider": "db"})["access_token"]
        rows = call("/chart/?q=(page_size:200,columns:!(id,slice_name,viz_type,datasource_name_text,dashboards.dashboard_title))", token=tok)["result"]
    except Exception as e:  # noqa: BLE001 - Superset tắt: chart giữ trống, lần sau điền
        print("bỏ qua chart (Superset không trả lời):", type(e).__name__)
        return {}
    out = {}
    for r in rows:
        boards = ", ".join(d["dashboard_title"] for d in r.get("dashboards") or []) or "chưa gắn dashboard"
        out[str(r["id"])] = (f"Biểu đồ «{r['slice_name']}» (loại {r['viz_type']}) trên dashboard {boards}. Đọc bảng {r.get('datasource_name_text') or 'không rõ'} "
                             "của tầng mart. Tạo và sửa ở Superset, không sửa ở đây.")
    return out


def column_text(table, col):
    name = col["name"]
    if name in CFG["columns_exact"]:
        return CFG["columns_exact"][name]
    for pat, text in CFG["columns_patterns"]:
        if re.search(pat, name):
            return text.format(n=name)
    return f"Cột {name} (kiểu {str(col.get('dataType', '')).lower()}) của bảng {table}."


def table_text(name):
    t = CFG["tables"]
    if name in t:
        return t[name]
    for prefix, key, strip in (("cdc_state_ioc_public__", "cdc_state", 22), ("cdc_ioc_public__", "cdc_changelog", 16)):
        if name.startswith(prefix):
            return CFG[key].format(t=name[strip:])
    return CFG["cdc_old_table"] if name.startswith(("cdc_public__", "cdc_state_public__")) else None


def main():
    for d in entities("/databases"):
        fill("databases", "database", d, CFG["databases"].get(d["name"]))
    for s in entities("/databaseSchemas"):
        fill("databaseSchemas", "schema", s, CFG["schemas"].get(s["name"]))
    for t in entities("/topics"):
        n = t["name"]
        text = CFG["topics"].get(n) or (CFG["topics"]["cdc_ioc"].format(t=n.split("__", 1)[-1]) if n.startswith("raw.cdc_ioc_public__")
                                         else CFG["topics"]["cdc_old"] if n.startswith("raw.cdc_public__") else None)
        fill("topics", "topic", t, text)
    for c in entities("/containers"):
        n = c["name"]
        tail = n.split("/", 1)[-1]
        # Thư mục tầng (mart/ quality/ tmp/) gom nhiều schema; schema nằm ở warehouse/<tầng>/<schema> hoặc warehouse/<schema>.
        leaf = n.rsplit("/", 1)[-1]
        text = CFG["containers"].get(n) or (CFG["containers"].get("tier_" + leaf) if n in ("warehouse/" + leaf, leaf) and leaf in ("mart", "quality", "tmp")
                                            else CFG["containers"]["warehouse_audit"] if leaf.startswith("audit_mart_") or leaf == "dbt_test__audit"
                                            else CFG["containers"]["warehouse_schema"].format(s=leaf) if "warehouse/" in n else None)
        fill("containers", "container", c, text)
    for a in entities("/apiCollections"):
        fill("apiCollections", "api collection", a, CFG["api_collections"].get(a["name"]))
    for d in entities("/dashboards"):
        fill("dashboards", "dashboard", d, CFG["dashboards"].get(d.get("displayName") or d["name"]))
    texts = superset_chart_texts()
    for c in entities("/charts"):
        fill("charts", "chart", c, texts.get(c["name"]))
    for t in entities("/tables", "columns"):
        fill("tables", "bảng", t, table_text(t["name"]))
        ops = [{"op": "add", "path": f"/columns/{i}/description", "value": column_text(t["name"], c)}
               for i, c in enumerate(t.get("columns", [])) if empty(c)]
        if ops:
            om.call("PATCH", f"/tables/{t['id']}", ops, "application/json-patch+json")
            done["cột"] = done.get("cột", 0) + len(ops)
    print("đã điền mô tả:", ", ".join(f"{k} {v}" for k, v in done.items()) or "không có gì thiếu")


if __name__ == "__main__":
    main()
