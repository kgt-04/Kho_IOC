#!/usr/bin/env python3
"""Tạo/cập nhật KPI (Metric) NHÁP trong OpenMetadata từ chart Superset. Idempotent.

Nguồn: đặc tả chart (scripts/bi/superset_charts.py -> SQL mỗi chart) + chart đã đồng bộ trong OM (để lấy dashboard,
domain). Mỗi chart "số lớn" = 1 KPI; chart khác chỉ lấy nếu infra/openmetadata/metrics-overrides.yaml khai `them: true`.
KPI chỉ là TỪ ĐIỂN (ý nghĩa, công thức), không phải kiểm tra dữ liệu. Tạo mới: ghi đủ. Đã có: chỉ điền chỗ trống,
trừ trường khai trong yaml (luôn áp lại). Chạy: python3 scripts/tools/om-build-metrics.py
"""
import importlib
import re
import sys
import unicodedata
from pathlib import Path

import yaml

sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "scripts/bi"))
om = importlib.import_module("om-api-client")
from superset_charts import DASHBOARDS  # noqa: E402

TAG = "TrangThaiMetric.BanNhapChoNghiepVuDuyet"
OWNER = yaml.safe_load((ROOT / "infra/openmetadata/catalog-descriptions.yaml").read_text(encoding="utf-8"))["owner_team"]["name"]
OVR = (yaml.safe_load((ROOT / "infra/openmetadata/metrics-overrides.yaml").read_text(encoding="utf-8")) or {}).get("charts") or {}
PRODUCTS = yaml.safe_load((ROOT / "infra/openmetadata/data-products.yaml").read_text(encoding="utf-8"))["products"]
DOMAIN_OF = {om.dashboard_fqn(p): k for k, p in PRODUCTS.items()}  # "ioc-superset.15" -> tien_do_bieu


def slug(text: str) -> str:
    t = unicodedata.normalize("NFD", text.replace("đ", "d").replace("Đ", "D"))
    return re.sub(r"[^a-z0-9]+", "_", "".join(c for c in t if not unicodedata.combining(c)).lower()).strip("_")[:60]


def describe(sql: str):
    """Từ SQL chart -> (loại, đơn vị OM, cách tính bằng lời, bảng mart, điều kiện)."""
    s = re.sub(r"\s+", " ", sql)
    mart = (re.search(r"from (mart_\w+\.\w+)", s, re.I) or [None, "?"])[1]
    cond = (re.search(r" where (.+?)(?: group by| order by| limit|$)", s, re.I) or [None, ""])[1]
    if re.search(r"100\.0 \*", s):
        kind, how = "PERCENTAGE", "Tỷ lệ phần trăm (phần thỏa điều kiện chia tổng số dòng)"
    elif m := re.search(r"count\(distinct (\w+)\)", s, re.I):
        kind, how = "COUNT", f"Đếm số giá trị khác nhau của cột `{m[1]}`"
    elif m := re.search(r"count\((\w+)\)", s, re.I):
        kind, how = "COUNT", f"Đếm số dòng có giá trị ở cột `{m[1]}`"
    elif re.search(r"count\(\*\)", s, re.I):
        kind, how = "COUNT", "Đếm số dòng"
    elif m := re.search(r"avg\((\w+)\)", s, re.I):
        kind, how = "AVERAGE", f"Trung bình cột `{m[1]}`"
    elif m := re.search(r"sum\((\w+)\)", s, re.I):
        kind, how = "SUM", f"Tổng cột `{m[1]}`"
    elif m := re.search(r"min\((\w+)\)", s, re.I):
        kind, how = "MIN", f"Giá trị nhỏ nhất của cột `{m[1]}`"
    else:
        kind, how = "OTHER", "Xem công thức SQL"
    return kind, how, mart, cond


def unit_of(title: str, kind: str):
    low = title.lower()
    text = next((u for k, u in (("tỷ đồng", "tỷ đồng"), ("(%)", "%"), ("%", "%"), ("µg", "µg/m³"), ("phút", "phút"), ("giờ", "giờ")) if k in low), "")
    return ("PERCENTAGE" if kind == "PERCENTAGE" or text == "%" else "COUNT" if kind == "COUNT" else "OTHER"), text


def ensure_tag():
    """Tag nhãn bản nháp: OM mới dựng chưa có; PUT = tạo hoặc cập nhật, chạy lại an toàn."""
    om.call("PUT", "/classifications", {"name": "TrangThaiMetric", "description": "Trạng thái duyệt của KPI (Metrics)",
                                        "mutuallyExclusive": True})
    om.call("PUT", "/tags", {"classification": "TrangThaiMetric", "name": "BanNhapChoNghiepVuDuyet",
                             "displayName": "Bản nháp - chờ nghiệp vụ duyệt",
                             "description": "KPI tự sinh từ chart Superset, chưa được nghiệp vụ duyệt."})


def main():
    ensure_tag()
    dash_fqn = {d["displayName"]: d["fullyQualifiedName"] for d in om.listing("/dashboards?service=ioc-superset")}
    owners = {t["name"]: "team" for t in om.listing("/teams")}
    uid = lambda name: [{"id": om.call("GET", f"/{'teams' if owners.get(name) else 'users'}/name/{name}")["id"],
                         "type": "team" if owners.get(name) else "user"}]
    seen, n = set(), {"tạo": 0, "điền thêm": 0, "áp yaml": 0, "giữ": 0}
    for dash in DASHBOARDS:
        domain = DOMAIN_OF.get(dash_fqn.get(dash["name"], ""))
        for card in dash["cards"]:
            o = OVR.get(card["name"]) or {}
            if o.get("bo") or (card["display"] != "scalar" and not o.get("them")):
                continue
            title = o.get("ten") or card["name"]
            name = slug(title)
            if name in seen:
                name += "_" + slug(dash["name"].split(".")[0])
            seen.add(name)
            kind, how, mart, cond = describe(card["sql"])
            unit_kind, unit = unit_of(title, kind)
            want = {
                "displayName": title, "metricType": kind, "unitOfMeasurement": unit_kind,
                **({"customUnitOfMeasurement": unit or "giá trị"} if unit_kind == "OTHER" else {}),
                "description": o.get("mo_ta") or (
                    f"{how} trong bảng `{mart}`" + (f", chỉ tính dòng thỏa `{cond}`" if cond else "") + "."
                    + (f" Đơn vị: {unit}." if unit else "") + f" Hiện trên dashboard «{dash['name']}», chart «{card['name']}» (Superset)."
                    " BẢN NHÁP tự sinh từ câu truy vấn của chart, chờ nghiệp vụ duyệt."),
                "metricExpression": {"language": "SQL", "code": o.get("cong_thuc") or card["sql"]},
            }
            cur = om.call("GET", f"/metrics/name/{name}?fields=owners,tags,domains", missing_ok=True)
            if not cur:
                body = {"name": name, **want, "tags": [{"tagFQN": TAG, "source": "Classification"}], "owners": uid(OWNER)}
                if domain:
                    body["domains"] = [domain]
                om.call("POST", "/metrics", body)
                n["tạo"] += 1
                continue
            ops = []
            for f in ("displayName", "description", "metricExpression", "metricType", "unitOfMeasurement", "customUnitOfMeasurement"):
                if f not in want:
                    continue
                forced = (f == "displayName" and o.get("ten")) or (f == "description" and o.get("mo_ta")) \
                    or (f == "metricExpression" and o.get("cong_thuc"))
                if forced and cur.get(f) != want[f]:
                    ops.append({"op": "add", "path": f"/{f}", "value": want[f]})
                    n["áp yaml"] += 1
                elif not cur.get(f):
                    ops.append({"op": "add", "path": f"/{f}", "value": want[f]})
            if o.get("chu_so_huu"):
                if [x["name"] for x in cur.get("owners") or []] != [o["chu_so_huu"]]:
                    ops.append({"op": "add", "path": "/owners", "value": uid(o["chu_so_huu"])})
            elif not cur.get("owners"):
                ops.append({"op": "add", "path": "/owners", "value": uid(OWNER)})
            if domain and not cur.get("domains"):
                ops.append({"op": "add", "path": "/domains", "value": [{"id": om.call("GET", f"/domains/name/{domain}")["id"], "type": "domain"}]})
            if ops:
                om.call("PATCH", f"/metrics/{cur['id']}", ops, content_type="application/json-patch+json")
                n["điền thêm"] += 1
            else:
                n["giữ"] += 1
    print("Metric:", n, "| tổng trong OM:", len(om.listing("/metrics")))


if __name__ == "__main__":
    main()
