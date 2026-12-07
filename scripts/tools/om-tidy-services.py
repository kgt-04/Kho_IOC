#!/usr/bin/env python3
"""Rà các service (connector) trong OpenMetadata: tên hiển thị tiếng Việt, mô tả (nếu trống), owner tạm (Team Đội dữ liệu,
nếu chưa có), domain nền tảng cho service không chứa bảng nhiều lĩnh vực; đặt tên hiển thị dễ hiểu cho dataset Superset
(ioc_dN_cNN -> tiêu đề chart). Dữ liệu ở mục services của infra/openmetadata/catalog-descriptions.yaml. Idempotent, không đè
mô tả/owner đã sửa tay. Chạy SAU ingest superset và om-enrich-catalog.py (cần Team).

  python3 scripts/tools/om-tidy-services.py
"""
import importlib
import sys
from pathlib import Path

import yaml

sys.dont_write_bytecode = True
om = importlib.import_module("om-api-client")
ROOT = Path(__file__).resolve().parents[2]
CFG = yaml.safe_load((ROOT / "infra" / "openmetadata" / "catalog-descriptions.yaml").read_text(encoding="utf-8"))


def patch(path, ops):
    om.call("PATCH", path, ops, "application/json-patch+json")


def main():
    team = om.call("GET", f"/teams/name/{CFG['owner_team']['name']}")
    changed = 0
    for name, c in CFG["services"].items():
        s = om.call("GET", f"/services/{c['kind']}/name/{name}?fields=owners,domains")
        ops = []
        if not s.get("displayName") or s["displayName"] == name:
            ops.append({"op": "add", "path": "/displayName", "value": c["displayName"]})
        if not s.get("description"):
            ops.append({"op": "add", "path": "/description", "value": c["description"]})
        if not s.get("owners"):
            ops.append({"op": "add", "path": "/owners", "value": [{"id": team["id"], "type": "team"}]})
        if c.get("domain") and not s.get("domains"):
            ops.append({"op": "add", "path": "/domains", "value": [{"id": om.call("GET", f"/domains/name/{c['domain']}")["id"], "type": "domain"}]})
        if ops:
            patch(f"/services/{c['kind']}/{s['id']}", ops)
            changed += 1
    models = 0
    for m in om.listing("/dashboard/datamodels?service=ioc-superset"):
        title = (m.get("description") or "").strip().splitlines()[0] if m.get("description") else ""
        if title and len(title) <= 60 and m.get("displayName") != title:
            patch(f"/dashboard/datamodels/{m['id']}", [{"op": "add", "path": "/displayName", "value": title}])
            models += 1
    print(f"Service đã chỉnh: {changed}/{len(CFG['services'])}; dataset Superset đổi tên hiển thị: {models}")


if __name__ == "__main__":
    main()
