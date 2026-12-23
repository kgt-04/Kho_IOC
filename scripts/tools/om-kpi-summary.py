#!/usr/bin/env python3
"""Gắn vào MÔ TẢ mỗi chart/KPI (OpenMetadata) một khối "Cấu thành" tóm tắt theo tầng, để không phải mở đồ thị lineage rối.

  python3 scripts/tools/om-kpi-summary.py [--dry-run]

Mỗi chart: dataset Superset -> bảng mart -> dwh -> silver -> raw -> bảng nguồn, DAG nạp, số bảng mỗi tầng, và liên kết bấm được
tới từng bảng. Khối được nhận diện bằng dòng đầu "Cấu thành (tự sinh...)" và dòng cuối "Tổng N bảng trong chuỗi." nên chạy lại chỉ thay khối đó, phần mô tả khác giữ nguyên.
KPI (Metric) cùng tên với một chart được gắn cùng khối. Chạy cuối om-sync-all (sau lineage và metrics). Idempotent.
"""
import importlib
import os
import re
import sys

sys.dont_write_bytecode = True
om = importlib.import_module("om-api-client")
PUB = os.getenv("OM_PUBLIC_URL", "http://127.0.0.1:8585").rstrip("/")
DRY = "--dry-run" in sys.argv
HEAD = "**Cấu thành (tự sinh, đừng sửa tay)**"   # OM xóa chú thích HTML nên nhận diện khối bằng dòng đầu và dòng cuối hiển thị
BLOCK = re.compile(r"\n*" + re.escape(HEAD) + r".*?Tổng \d+ bảng trong chuỗi\.\n?", re.S)
SHOW = 3  # tối đa số tên bảng nêu ra mỗi tầng; phần còn lại ghi "+N"
cache = {}


def up(kind, eid):
    key = (kind, eid)
    if key not in cache:
        cache[key] = om.call("GET", f"/lineage/{kind}/{eid}?upstreamDepth=1&downstreamDepth=0", missing_ok=True) or {}
    return cache[key]


def parents(kind, eid):
    g = up(kind, eid)
    nodes = {n["id"]: n for n in g.get("nodes", [])}
    return [nodes[e["fromEntity"]] for e in g.get("upstreamEdges", []) if e["toEntity"] == eid and e["fromEntity"] in nodes]


def layer(fqn):
    p = fqn.split(".")
    if "ioc-laocai-nguon" in p[0]:
        return "nguon"
    sch = p[2] if len(p) > 3 else ""
    return "mart" if sch.startswith("mart_") else sch if sch in ("dwh", "silver", "raw", "dq", "gov") else "khac"


def link(kind, fqn, label=None):
    return f"[{label or fqn.split('.', 2)[-1]}]({PUB}/{kind}/{fqn})"


def trace(ent, kind="chart"):
    seen, front, datasets = {}, [(kind, ent["id"])], []
    while front:
        nxt = []
        for kind, eid in front:
            for n in parents(kind, eid):
                if n["id"] in seen:
                    continue
                seen[n["id"]] = n
                if n["type"] == "dashboardDataModel":
                    datasets.append(n)
                nxt.append((n["type"], n["id"]))
        front = nxt
    return seen, datasets


def block(ent, kind="chart"):
    seen, datasets = trace(ent, kind)
    by = {}
    if kind == "table":   # KPI đi từ bảng mart: tự bản thân bảng mart cũng là một tầng của chuỗi
        seen[ent["id"]] = {"type": "table", "fullyQualifiedName": ent["fullyQualifiedName"]}
    for n in seen.values():
        if n["type"] == "table":
            by.setdefault(layer(n["fullyQualifiedName"]), []).append(n["fullyQualifiedName"])
    if not by:
        return None
    names = {"mart": "Bảng mart (người dùng thấy)", "dwh": "Kho dùng chung (dwh)", "silver": "Dữ liệu đã làm sạch (silver)",
             "raw": "Bản sao nguồn (raw)", "nguon": "Bảng nguồn Postgres", "dq": "Kiểm tra chất lượng"}
    lines = [HEAD + " — đi từ trên xuống: chart ← dataset ← mart ← dwh ← silver ← raw ← nguồn", ""]
    if datasets:
        lines.append("- **Dataset Superset:** " + ", ".join(link("dashboardDataModel", d["fullyQualifiedName"], d.get("displayName") or d["name"]) for d in datasets[:SHOW]))
    for key in ("mart", "dwh", "silver", "raw", "nguon", "dq"):
        fq = sorted(by.get(key, []))
        if fq:
            more = f", +{len(fq) - SHOW} bảng khác" if len(fq) > SHOW else ""
            lines.append(f"- **{names[key]} ({len(fq)}):** " + ", ".join(link("table", f) for f in fq[:SHOW]) + more)
    dags = sorted({"ingest_raw_" + f.split(".")[-1].split("__")[0] for f in by.get("raw", [])
                   if "__" in f.split(".")[-1] and not f.split(".")[-1].startswith(("ext_", "cdc_", "iot__"))})
    if dags:
        lines.append("- **DAG nạp từ nguồn:** " + ", ".join(f"`{d}`" for d in dags[:SHOW]) + (f", +{len(dags) - SHOW}" if len(dags) > SHOW else ""))
    lines += ["", "Xem đồ thị: tab **Lineage** của chart này, mở rộng từng tầng bằng mũi tên; bật **Column Level Lineage** để thấy cột. "
                  f"Tổng {sum(len(v) for v in by.values())} bảng trong chuỗi."]
    return "\n".join(lines)


def apply(kind, ent, text):
    cur = ent.get("description") or ""
    body = BLOCK.sub("", cur).rstrip()
    new = (body + "\n\n" if body else "") + text
    if new == cur:
        return False
    if not DRY:
        om.call("PATCH", f"/{kind}/{ent['id']}", [{"op": "add" if "description" not in ent else "replace", "path": "/description", "value": new}],
                content_type="application/json-patch+json")
    return True


def main():
    charts = om.listing("/charts?service=ioc-superset&fields=description")
    metrics = {m["displayName"].strip().lower(): m for m in om.listing("/metrics?fields=description") if m.get("displayName")}
    done = skipped = metric_done = 0
    for c in charts:
        text = block(c)
        if not text:
            skipped += 1
            continue
        done += apply("charts", c, text)
        m = metrics.get((c.get("displayName") or "").strip().lower())
        if m:
            metric_done += apply("metrics", m, text)
            metrics.pop((c.get("displayName") or "").strip().lower())
    # KPI không trùng tên chart nào: lấy bảng mart nêu trong mô tả ("... trong bảng `mart_x.y`") rồi đi ngược từ bảng đó
    for m in metrics.values():
        mt = re.search(r"(mart_[a-z0-9_]+\.[a-z0-9_]+)", m.get("description") or "")
        tbl = om.call("GET", f"/tables/name/ioc-trino.iceberg.{mt.group(1)}", missing_ok=True) if mt else None
        text = block(tbl, "table") if tbl else None
        if text:
            metric_done += apply("metrics", m, text)
    print(f"chart: {len(charts)}, cập nhật {done}, bỏ qua (chưa có lineage) {skipped}; KPI cập nhật: {metric_done}" + (" (DRY RUN)" if DRY else ""))


if __name__ == "__main__":
    main()
