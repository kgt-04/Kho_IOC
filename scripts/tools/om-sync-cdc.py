#!/usr/bin/env python3
"""Đưa CDC vào OpenMetadata: 2 connector Kafka Connect (Debezium nguồn, Iceberg sink) kèm trạng thái, độ trễ slot Postgres,
và lineage MỘT ĐƯỜNG THẲNG cho từng bảng: bảng nguồn -> topic Redpanda -> changelog Iceberg -> cdc_state -> silver.
Không gắn pipeline lên cạnh lineage (tránh hình quạt); tên connector ghi trong mô tả cạnh. Idempotent.

  set -a; . ./.env; set +a; python3 scripts/tools/om-sync-cdc.py
"""
import datetime as dt
import importlib
import json
import subprocess
import sys
import urllib.request

sys.dont_write_bytecode = True
om = importlib.import_module("om-api-client")
desc = importlib.import_module("om-pipeline-description")

SVC, CONNECT = "ioc-kafka-connect", "http://localhost:8083"
TABLES = ("report_form", "report_sheet", "report_row", "report_cell")
SRC, TOPIC, ICE = "ioc-laocai-nguon.ioc_laocai.public", 'ioc-redpanda."raw.cdc_ioc_public__{t}"', "ioc-trino.iceberg"
CONNECTORS = {
    "cdc-ioc-source": ("Debezium: đọc WAL Postgres ioc_laocai (slot dbz_ioc_cdc), phát mỗi thay đổi thành sự kiện lên topic Redpanda.",
                       ("doc_wal_postgres", "phat_su_kien_len_redpanda")),
    "iceberg-sink-raw-cdc-ioc": ("Iceberg sink: ghi sự kiện từ topic vào bảng changelog cdc_ioc_public__* ở Iceberg raw (chỉ thêm, không sửa).",
                                 ("doc_topic_redpanda", "ghi_changelog_iceberg")),
}


def connect_state(name):
    try:
        with urllib.request.urlopen(f"{CONNECT}/connectors/{name}/status", timeout=10) as r:
            s = json.load(r)
        states = [s["connector"]["state"]] + [t["state"] for t in s["tasks"]]
        return states, all(x == "RUNNING" for x in states)
    except Exception as e:  # Connect tắt/lỗi: ghi nhận là lỗi, không làm hỏng cả lần đồng bộ
        return [f"không phản hồi ({type(e).__name__})"], False


def slot_lag():
    sql = "select active, pg_size_pretty(pg_wal_lsn_diff(pg_current_wal_lsn(), confirmed_flush_lsn)) from pg_replication_slots where slot_name='dbz_ioc_cdc'"
    r = subprocess.run(["docker", "exec", "ioc-laocai-pg18", "psql", "-U", "postgres", "-d", "ioc_laocai", "-At", "-F", " | ", "-c", sql],
                       capture_output=True, text=True)
    return r.stdout.strip() or "không đọc được"


def link(src, dst, note):
    om.call("PUT", "/lineage", {"edge": {"fromEntity": {"id": src[1]["id"], "type": src[0]}, "toEntity": {"id": dst[1]["id"], "type": dst[0]},
                                         "lineageDetails": {"source": "Manual", "description": note}}})


def entity(kind, fqn):
    path = {"table": "tables", "topic": "topics"}[kind]
    e = om.call("GET", f"/{path}/name/{om.q(fqn)}", missing_ok=True)
    return (kind, e) if e else None


def pipeline(name, text, tasks, states, ok, lag):
    old = om.call("GET", f"/pipelines/name/{om.q(f'{SVC}.{name}')}", missing_ok=True) or {}
    body = (f"{text}\n\n**Trạng thái hiện tại:** {', '.join(states)}.\n\n**Slot `dbz_ioc_cdc` (đang chạy | WAL chưa xác nhận):** {lag}. "
            "WAL tăng khi connector dừng, và có thể làm đầy đĩa DB nguồn (đã đặt trần `max_slot_wal_keep_size` 2 GB).\n\n"
            "**Bảng liên quan:** report_form, report_sheet, report_row, report_cell (schema public của ioc_laocai).")
    om.call("PUT", "/pipelines", {"name": name, "service": SVC, "sourceUrl": f"{CONNECT}/connectors/{name}/status",
            "description": desc.merge(old.get("description"), body),
            "tasks": [{"name": t, "downstreamTasks": tasks[i + 1:i + 2]} for i, t in enumerate(tasks)]})
    status = "Successful" if ok else "Failed"
    om.call("PUT", f"/pipelines/{om.q(f'{SVC}.{name}')}/status", {"timestamp": int(dt.datetime.now().timestamp() * 1000), "executionStatus": status,
            "taskStatus": [{"name": t, "executionStatus": status} for t in tasks]})
    print(f"pipeline {name}: {', '.join(states)}")


def main():
    om.call("PUT", "/services/pipelineServices", {"name": SVC, "serviceType": "CustomPipeline",
            "connection": {"config": {"type": "CustomPipeline"}},
            "description": "Kafka Connect: chạy 2 connector của luồng CDC (Debezium đọc DB nguồn, Iceberg sink ghi vào kho)."})
    lag = slot_lag()
    for name, (text, tasks) in CONNECTORS.items():
        states, ok = connect_state(name)
        pipeline(name, text, tasks, states, ok, lag)
    for t in TABLES:
        chain = [entity("table", f"{SRC}.{t}"), entity("topic", TOPIC.format(t=t)), entity("table", f"{ICE}.raw.cdc_ioc_public__{t}"),
                 entity("table", f"{ICE}.raw.cdc_state_ioc_public__{t}"), entity("table", f"{ICE}.silver.stg_{t}")]
        notes = ["Debezium (cdc-ioc-source) đọc WAL rồi phát sự kiện", "Iceberg sink ghi mỗi sự kiện thành 1 dòng changelog",
                 "dbt gộp changelog thành trạng thái mới nhất (cdc_state)", "silver đọc cdc_state thay cho nạp batch"]
        for (a, b), note in zip(zip(chain, chain[1:]), notes):
            if a and b:
                link(a, b, note)
            elif b is None and a is chain[3]:
                print(f"  {t}: chưa có model silver nào dùng cdc_state, lineage dừng ở cdc_state")
            else:
                print(f"  bỏ qua một cạnh của {t}: thiếu thực thể")
    print("lineage CDC: mỗi bảng một đường thẳng nguồn -> topic -> changelog -> cdc_state (-> silver nếu có)")


if __name__ == "__main__":
    main()
