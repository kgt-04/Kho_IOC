#!/usr/bin/env python3
"""Nối lineage NGUỒN -> raw trong OpenMetadata bằng API. Idempotent, không ghi đè cạnh do dbt tạo.

  python3 scripts/tools/om-add-lineage.py      (chạy sau om-ingest.sh postgres, redpanda, trino, dbt)

Bốn luồng: bảng Postgres ioc_laocai -> raw; biểu phẳng (cạnh đại diện); CDC report_* -> topic -> raw.cdc_ioc_*
-> cdc_state; API trạm -> topic -> raw.iot__stations_raw; file và đoạn qua gateway do om-sync-gateway.py nối (chạy TRƯỚC script này).
Tên DAG nạp chỉ ghi vào MÔ TẢ cạnh (gắn pipeline lên cạnh làm lineage của DAG thành hình quạt không đọc được).
"""
import importlib
import sys

sys.dont_write_bytecode = True
om = importlib.import_module("om-api-client")

SRC, RAW, TOPIC = "ioc-laocai-nguon.ioc_laocai", "ioc-trino.iceberg.raw", "ioc-redpanda"
API_SVC = "ioc-api-tram-quan-trac"
CDC_TABLES = ["report_form", "report_sheet", "report_row", "report_cell"]
REP_LIMIT = 8  # số bảng biểu phẳng đại diện mỗi kho; catalog chỉ nạp đúng các bảng này (om-trim-catalog.py)
stats = {}


def edge(group, src, dst, note, dag_id=None):
    """src, dst = (loại, thực thể). Cạnh đã có nguồn khác Manual (dbt...) thì giữ nguyên."""
    s = stats.setdefault(group, {"mới": 0, "cập nhật": 0, "giữ nguyên": 0})
    old = om.call("GET", f"/lineage/getLineageEdge/{src[1]['id']}/{dst[1]['id']}", missing_ok=True)
    details = (old or {}).get("edge", old or {})
    details = details.get("lineageDetails", details) or {}
    note += f" DAG phụ trách: {dag_id}." if dag_id else ""
    keep_pipe = details.get("pipeline") if (details.get("pipeline") or {}).get("fullyQualifiedName", "").startswith("ioc-airflow-tac-vu.") else None
    if old and (details.get("source", "Manual") != "Manual"
                or (details.get("description") == note and (not details.get("pipeline") or keep_pipe))):
        s["giữ nguyên"] += 1
        return
    new = {"source": "Manual", "description": note}
    if keep_pipe:  # nút tác vụ riêng của bảng đích (om-link-task-nodes.py) không bị gỡ
        new["pipeline"] = {"id": keep_pipe["id"], "type": "pipeline"}
    om.call("PUT", "/lineage", {"edge": {"fromEntity": {"id": src[1]["id"], "type": src[0]},
                                         "toEntity": {"id": dst[1]["id"], "type": dst[0]},
                                         "lineageDetails": new}})
    s["cập nhật" if old else "mới"] += 1


def table_map(path):
    return {t["fullyQualifiedName"].lower(): t for t in om.listing(path)}


def postgres_lineage(src, raw):
    for fqn, table in src.items():
        schema, name = (p.strip('"') for p in fqn.split(".")[-2:])
        sn = schema.replace("-", "_")              # schema 'kho-ioc' -> raw kho_ioc__* (cùng quy tắc generate-dbt-lakehouse-raw.py)
        target = raw.get(f"{RAW}.{sn}__{name}".lower())
        if target:
            edge("bảng nguồn -> raw", ("table", table), ("table", target),
                 "Nạp hằng đêm qua Trino (catalog src_ioc, role chỉ đọc).", f"ingest_raw_{sn}")


def bieu_lineage(src, raw):
    for fqn, target in raw.items():
        name = fqn.split(".")[-1]
        if not name.startswith("bieu_so_lieu__"):
            continue
        schema = f"ioc_{name.split('__')[1]}_bieu"
        prefix = f"{SRC}.{schema}.".lower()
        tables = sorted(k for k in src if k.startswith(prefix))
        data = [k for k in tables if not k[len(prefix):].startswith("_") and f"{RAW}.{schema}__{k[len(prefix):]}" not in raw]
        for key in data[:REP_LIMIT]:
            edge("biểu phẳng -> raw (đại diện)", ("table", src[key]), ("table", target),
                 f"Cạnh đại diện ({len(data)} bảng mẫu): mọi biểu phẳng của schema {schema} được unpivot vào bảng này; "
                 "các bảng biểu còn lại không nạp vào catalog nên không vẽ.", "ingest_raw_bieu_phang")
        for catalog, dest in (("_bieu", "bieu__danh_muc"), ("_cot", "bieu__cot")):
            if prefix + catalog in src and f"{RAW}.{dest}" in raw:
                edge("danh mục biểu -> raw", ("table", src[prefix + catalog]), ("table", raw[f"{RAW}.{dest}"]),
                     f"Gộp bảng {catalog} của các kho biểu phẳng.", "ingest_raw_bieu_phang")
                if catalog == "_bieu":
                    edge("danh mục biểu -> raw", ("table", src[prefix + catalog]), ("table", target),
                         "Danh sách biểu cần unpivot.", "ingest_raw_bieu_phang")


def cdc_lineage(src, raw):
    for name in CDC_TABLES:
        topic = om.call("GET", f"/topics/name/{om.q(f'{TOPIC}.' + chr(34) + f'raw.cdc_ioc_public__{name}' + chr(34))}")
        log, state = raw[f"{RAW}.cdc_ioc_public__{name}"], raw[f"{RAW}.cdc_state_ioc_public__{name}"]
        edge("CDC", ("table", src[f"{SRC}.public.{name}"]), ("topic", topic), "Debezium (connector cdc-ioc-source).")
        edge("CDC", ("topic", topic), ("table", log), "Iceberg Kafka Connect sink, append-only.")
        edge("CDC", ("table", log), ("table", state), "dbt incremental merge dựng trạng thái hiện tại (xử lý delete).")


def iot_lineage(raw):
    om.call("PUT", "/services/apiServices", {"name": API_SVC, "serviceType": "Rest",
            "description": "API đối tác trạm quan trắc (khai báo tay; khóa nằm ngoài OpenMetadata)."})
    base = "https://iot.ccam.io.vn/v1/open"
    om.call("PUT", "/apiCollections", {"name": "open-v1", "service": API_SVC, "endpointURL": base})
    om.call("PUT", "/apiEndpoints", {
        "name": "stations", "apiCollection": f"{API_SVC}.open-v1", "endpointURL": base + "/stations",
        "requestMethod": "GET",
        "description": "Poller ioc-iot-poller lấy chi tiết trạm. Hai đường: (1) đường lạnh: topic iot.stations.raw -> "
                       "lakehouse; (2) đường nóng: poller ghi thẳng TimescaleDB iot-db cho dashboard HTML và cảnh báo "
                       "(DAG iot_alerts). Đường nóng chỉ ghi mô tả, không có thực thể trong catalog."})
    topic = om.call("GET", f"/topics/name/{om.q(TOPIC + '.' + chr(34) + 'iot.stations.raw' + chr(34))}", missing_ok=True)
    target = raw.get(f"{RAW}.iot__stations_raw")
    if not topic or not target:   # chưa dựng IoT (profile iot): bỏ qua, không làm hỏng cả luồng đồng bộ
        print("IoT: chưa có topic iot.stations.raw hoặc bảng raw.iot__stations_raw -> bỏ qua cạnh lineage IoT")
        return
    edge("IoT", ("topic", topic), ("table", target), "Connector iceberg-sink-iot-stations-raw, append-only.")


def main():
    src, raw = table_map(f"/tables?database={SRC}"), table_map(f"/tables?databaseSchema={RAW}")
    postgres_lineage(src, raw)
    bieu_lineage(src, raw)
    cdc_lineage(src, raw)
    iot_lineage(raw)
    for group, s in stats.items():
        print(f"{group:32} " + " ".join(f"{k}={v}" for k, v in s.items()))
    # Kiểm chứng: đếm bảng raw (bỏ sandbox cũ) có ít nhất một cạnh đi vào.
    bare = []
    for fqn, t in raw.items():
        name = fqn.split(".")[-1]
        if name.startswith(("cdc_public__", "cdc_state_public__")):
            continue
        g = om.call("GET", f"/lineage/table/{t['id']}?upstreamDepth=1&downstreamDepth=0")
        if not g.get("upstreamEdges"):
            bare.append(name)
    total = sum(not k.split(".")[-1].startswith(("cdc_public__", "cdc_state_public__")) for k in raw)
    print(f"Bảng raw có nguồn phía trước: {total - len(bare)}/{total}" + (f"; thiếu: {bare}" if bare else ""))


if __name__ == "__main__":
    main()
