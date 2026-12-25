#!/usr/bin/env python3
"""Lineage đầu vào/đầu ra cho các luồng chưa có nút nguồn hoặc đích trên OpenMetadata. Idempotent, chỉ ghi metadata.

  python3 scripts/tools/om-sync-analytics.py [--dry-run]     (chạy SAU om-ingest trino và om-sync-airflow.py)

1. Đồng bộ analytics: API analytics.laocai.gov.vn -> raw.ext_sync__* -> bản xuất (container export-<nhóm>) -> file zip giao đối tác.
   Nhóm lấy từ src/data_loader/analytics_sync/watchlist.json; nhóm có `export.enabled=false` (ngân sách) không có bản xuất.
2. Crawl: API -> raw.ext_analytics__* (còn) và API -> crawl_silver.* (bảng đã bị xóa raw theo thiết kế luồng crawl: raw xóa sau khi
   đối chiếu từng lô, silver giữ lại).
3. Quản trị gov: pipeline Airflow ghi vào bảng gov tương ứng (ingest_log, dq_violation, dq_report_log, recon_result).
"""
import importlib
import json
import sys
from pathlib import Path

sys.dont_write_bytecode = True
om = importlib.import_module("om-api-client")
ROOT = Path(__file__).resolve().parents[2]
DRY = "--dry-run" in sys.argv
API, COLL = "ioc-analytics-laocai", "analytics-laocai-gov-vn"
STORE = "ioc-giao-doi-tac"
TR = "ioc-trino.iceberg"
URL = "https://analytics.laocai.gov.vn"
ZIP = "du-lieu-ioc-lao-cai-moi-nhat.zip"
GOV_WRITER = {   # bảng gov -> DAG ghi vào (ioc-airflow.<dag>)
    "ingest_log": ["ingest_files_demo"], "dq_violation": ["ingest_files_demo"],
    "dq_report_log": ["ingest_files_demo", "bao_loi_db"], "recon_result": ["core_silver_dwh", "ingest_files_demo"],
    "analytics_sync_log": ["dong_bo_analytics"],
    "run_log": ["core_silver_dwh"],   # dbt on-run-end ghi mọi lần chạy dbt; gắn DAG lõi đại diện (pii_register là seed dbt nên không gắn)
}
n_edges = 0


def link(src, dst, note):
    global n_edges
    n_edges += 1
    if DRY:
        return
    om.call("PUT", "/lineage", {"edge": {"fromEntity": {"id": src[1]["id"], "type": src[0]},
            "toEntity": {"id": dst[1]["id"], "type": dst[0]},
            "lineageDetails": {"source": "Manual", "description": note}}})


def groups():
    w = json.loads((ROOT / "src/data_loader/analytics_sync/watchlist.json").read_text(encoding="utf-8"))
    return {k: v for k, v in w.items() if isinstance(v, dict) and ("databases" in v or "database_prefixes" in v)}


def group_of(alias, gs):
    for g, v in gs.items():
        if alias in v.get("databases", {}):
            return g
    for g, v in gs.items():
        if any(alias == p or alias.startswith(p + "_") for p in v.get("database_prefixes", {})):
            return g
    return None


def main():
    gs = groups()
    om.call("PUT", "/services/apiServices", {"name": API, "serviceType": "Rest",
            "description": "Site analytics.laocai.gov.vn (nguồn dữ liệu dùng chung của tỉnh). Chỉ gọi endpoint ĐỌC bằng token tài khoản quản trị (hết hạn 24 giờ)."})
    om.call("PUT", "/apiCollections", {"name": COLL, "service": API, "endpointURL": URL})
    ep_sync = om.call("PUT", "/apiEndpoints", {"name": "dong-bo-nhom-du-lieu", "apiCollection": f"{API}.{COLL}", "endpointURL": URL, "requestMethod": "GET",
                      "description": "Đồng bộ theo watchlist (DAG dong_bo_analytics, 09:30 và 17:30): tải đủ bảng của các nhóm rồi ghi raw.ext_sync__*."})
    ep_crawl = om.call("PUT", "/apiEndpoints", {"name": "crawl-toan-bo", "apiCollection": f"{API}.{COLL}", "endpointURL": URL, "requestMethod": "GET",
                       "description": "Crawl theo lô (run_crawl_flow.py, kiểm thử độ phủ): tải -> raw -> dbt -> đối chiếu -> xóa raw, giữ crawl_silver."})
    om.call("PUT", "/services/storageServices", {"name": STORE, "serviceType": "CustomStorage",
            "connection": {"config": {"type": "CustomStorage"}}, "description": "Dữ liệu giao cho đối tác (bản xuất và file zip), nằm trên ổ máy chủ UAT."})
    zipc = om.call("PUT", "/containers", {"name": ZIP, "service": STORE,
                   "description": "File zip đóng từ bản xuất của các nhóm, gửi tay cho đối tác (data/giao-doi-tac/). Đóng lại sau mỗi lần đồng bộ; chỉ giữ bản mới nhất."})
    boxes = {}
    for g, v in gs.items():
        if (v.get("export") or {}).get("enabled", True):
            boxes[g] = om.call("PUT", "/containers", {"name": f"export-{g}", "service": STORE,
                               "description": f"Bản xuất nhóm {g} ({v.get('title','')}): data/export/{g}/ gồm manifest.json và tables/*.ndjson; nguồn của file zip và API mở /data/v1. Bỏ cột liên hệ và cá nhân."})
            link(("container", boxes[g]), ("container", zipc), f"dong_goi_zip gom bản xuất nhóm {g} vào file zip.")
    raws = om.listing(f"/tables?databaseSchema={TR}.raw")
    sync_n = crawl_n = 0
    for t in raws:
        name = t["name"]
        if name.startswith("ext_sync__"):
            alias = name.split("__")[1]
            link(("apiEndpoint", ep_sync), ("table", t), "Đồng bộ qua API bằng token; ghi đè bản mới nhất (dong_bo_analytics).")
            g = group_of(alias, gs)
            if g in boxes:
                link(("table", t), ("container", boxes[g]), f"Bản xuất của nhóm {g}: xuất cùng lúc với lần ghi raw (analytics_sync.export.publish).")
            sync_n += 1
        elif name.startswith("ext_analytics__"):
            link(("apiEndpoint", ep_crawl), ("table", t), "Crawl theo lô qua API (kiểm thử độ phủ).")
            crawl_n += 1
    has_raw = {t["name"] for t in om.listing(f"/tables?databaseSchema={TR}.crawl_silver")
               if om.call("GET", f"/lineage/table/{t['id']}?upstreamDepth=1&downstreamDepth=0").get("upstreamEdges")}
    silver_n = 0
    for t in om.listing(f"/tables?databaseSchema={TR}.crawl_silver"):
        if t["name"] not in has_raw:
            link(("apiEndpoint", ep_crawl), ("table", t), "Bảng silver giữ lại sau crawl; raw đã bị xóa theo thiết kế sau khi đối chiếu số dòng với silver.")
            silver_n += 1
    gov_n, gov_miss = 0, []
    for t in om.listing(f"/tables?databaseSchema={TR}.gov"):
        wr = GOV_WRITER.get(t["name"])
        pipes = [om.call("GET", f"/pipelines/name/ioc-airflow.{d}", missing_ok=True) for d in (wr or [])]
        pipes = [p for p in pipes if p]
        if not pipes:
            gov_miss.append(t["name"])
        for p in pipes:
            link(("pipeline", p), ("table", t), f"DAG {p['name']} ghi bảng quản trị này.")
            gov_n += 1
    print(f"ext_sync: {sync_n} bảng; crawl raw: {crawl_n}; crawl_silver không raw: {silver_n}; cạnh gov: {gov_n} (chưa gắn: {gov_miss}); tổng cạnh {n_edges}" + (" (DRY RUN)" if DRY else ""))


if __name__ == "__main__":
    main()