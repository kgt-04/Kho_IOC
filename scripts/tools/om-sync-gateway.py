#!/usr/bin/env python3
"""Đưa gateway và tool thu thập vào OpenMetadata: endpoint của cổng, pipeline thu thập (đơn vị được cấp mã, lịch sử
nhận file) và lineage file -> tool/cổng -> raw, API trạm -> cổng -> topic. Chỉ ĐỌC data/ingest, không đọc mã/băm ra ngoài.
Cấp/thu hồi mã vẫn làm bằng scripts/tools/ingest-token.py (OpenMetadata chỉ theo dõi). Idempotent.

  set -a; . ./.env; set +a; python3 scripts/tools/om-sync-gateway.py
"""
import datetime as dt
import importlib
import json
import sys
from pathlib import Path

sys.dont_write_bytecode = True
om = importlib.import_module("om-api-client")
desc = importlib.import_module("om-pipeline-description")  # soạn mô tả pipeline (khối auto + giữ chữ sửa tay)

ROOT = Path(__file__).resolve().parents[2]
GW, TOOL, FILES, API = "ioc-gateway", "ioc-collector", "ioc-file-ngoai", "ioc-api-tram-quan-trac"
BASE = "http://localhost:8090"
RAW = "ioc-trino.iceberg.raw"
FILE_TABLES = (("forms.csv", "ext_demo__forms"), ("sheets.csv", "ext_demo__sheets"), ("values.xlsx", "ext_demo__values"))


def read_json_lines(path):
    return [json.loads(x) for x in path.read_text(encoding="utf-8").splitlines() if x.strip()] if path.exists() else []


def endpoint(name, url, method, text):
    return om.call("PUT", "/apiEndpoints", {"name": name, "apiCollection": f"{GW}.cong-nguon-ngoai",
                   "endpointURL": url, "requestMethod": method, "description": text})


def link(src, dst, note, pipeline=None):
    # Không gắn pipeline lên cạnh (lineage của pipeline thành hình quạt); tên pipeline ghi vào mô tả cạnh.
    details = {"source": "Manual", "description": note + (f" Pipeline: {pipeline['name']}." if pipeline else "")}
    om.call("PUT", "/lineage", {"edge": {"fromEntity": {"id": src[1]["id"], "type": src[0]},
            "toEntity": {"id": dst[1]["id"], "type": dst[0]}, "lineageDetails": details}})


def unlink(src, dst):
    om.call("DELETE", f"/lineage/{src[0]}/{src[1]['id']}/{dst[0]}/{dst[1]['id']}", missing_ok=True)


def units(source):
    path = ROOT / "data" / "ingest" / "tokens.json"
    tokens = json.loads(path.read_text(encoding="utf-8")) if path.exists() else {}
    rows = [f"| `{k}` | {v['unit']} | {v['created'][:16]} | {'đã thu hồi ' + v['revoked'][:16] if v.get('revoked') else '**đang hiệu lực**'} |"
            for k, v in sorted(tokens.items(), key=lambda x: x[1]["created"]) if v["source"] == source]
    return "| Mã (id) | Đơn vị | Cấp lúc | Trạng thái |\n|---|---|---|---|\n" + ("\n".join(rows) or "| – | – | – | – |")


def collector(source):
    name = f"thu-thap-{source}"
    old = om.call("GET", f"/pipelines/name/{om.q(f'{TOOL}.{name}')}?fields=tasks", missing_ok=True) or {}
    old_tasks = {t["name"]: t.get("description") for t in old.get("tasks") or []}
    cfg_tasks = desc.manual(name, "collector")["tasks"]
    order = list(cfg_tasks)
    pipe = om.call("PUT", "/pipelines", {
        "name": name, "service": TOOL, "sourceUrl": f"{BASE}/ingest/health",
        "description": desc.merge(old.get("description"), desc.build_collector(name, units(source))),
        "tasks": [{"name": t, "description": desc.keep_task_text(old_tasks.get(t), cfg_tasks[t] + desc.TASK_MARK),
                   "downstreamTasks": order[i + 1:i + 2]} for i, t in enumerate(order)]})
    # Mỗi sự kiện kết thúc ở cổng = 1 lần chạy: complete = đạt; bị chặn/cách ly = lỗi.
    done = {"complete": ("Successful", "Successful", "Successful"), "rejected": ("Successful", "Failed", "Skipped"),
            "quarantined": ("Successful", "Failed", "Skipped"), "denied": ("Successful", "Failed", "Skipped")}
    events = [e for e in read_json_lines(ROOT / "data" / "ingest" / "access.log.jsonl")
              if e.get("source") == source and e.get("status") in done][-50:]
    names = ("tool_gui_file", "cong_kiem_tra", "du_bo_chuyen_inbox")
    for i, e in enumerate(events):
        stamp = int(dt.datetime.fromisoformat(e["time"]).timestamp() * 1000) + i
        states = done[e["status"]]
        om.call("PUT", f"/pipelines/{om.q(f'{TOOL}.thu-thap-{source}')}/status", {
            "timestamp": stamp, "executionStatus": "Successful" if e["status"] == "complete" else "Failed",
            "taskStatus": [{"name": n, "executionStatus": s} for n, s in zip(names, states)]})
    failed = sum(e["status"] != "complete" for e in events)
    print(f"pipeline thu-thap-{source}: {len(events)} lần ({len(events) - failed} đạt, {failed} bị chặn/cách ly)")
    return pipe


def main():
    om.call("PUT", "/services/apiServices", {"name": GW, "serviceType": "Rest",
            "description": "Gateway Nginx (giữ vai trò WSO2): MỌI nguồn ngoài đi qua đây. HTTP trên máy :8090, HTTPS :8490; hạn mức theo IP và theo mã đơn vị; nhật ký JSON. Xem docs/06-file-iot-camera.md."})
    om.call("PUT", "/apiCollections", {"name": "cong-nguon-ngoai", "service": GW, "endpointURL": BASE})
    om.call("PUT", "/services/pipelineServices", {"name": TOOL, "serviceType": "CustomPipeline",
            "connection": {"config": {"type": "CustomPipeline"}}, "description": "Tool thu thập file trên máy cán bộ."})
    om.call("PUT", "/services/storageServices", {"name": FILES, "serviceType": "CustomStorage",
            "connection": {"config": {"type": "CustomStorage"}}, "description": "File của đơn vị ngoài (bộ THỬ NGHIỆM)."})
    pipe = collector("demo")
    load = om.call("GET", "/pipelines/name/ioc-airflow.ingest_files_demo", missing_ok=True)
    for file, table in FILE_TABLES:
        box = om.call("PUT", "/containers", {"name": file, "service": FILES, "description": f"File {file} trên máy cán bộ."})
        ep = endpoint(f"ingest-{file.split('.')[0]}", f"{BASE}/ingest/v1/files#{file}", "POST",
                      f"Nhận `{file}`: kiểm mã đơn vị, đuôi, dung lượng, sha256; file lạ vào cách ly.")
        raw = om.call("GET", f"/tables/name/{RAW}.{table}")
        unlink(("container", box), ("table", raw))
        link(("container", box), ("apiEndpoint", ep), "Tool thu thập gửi qua HTTPS-ready, hiện HTTP localhost.", pipe)
        link(("apiEndpoint", ep), ("table", raw), "Đủ bộ -> inbox -> loader ghi Iceberg.", load)
    partner = om.call("GET", f"/apiEndpoints/name/{API}.open-v1.stations", missing_ok=True)
    proxy = endpoint("iot-partner", f"{BASE}/iot-partner/", "GET",
                     "Proxy API đối tác trạm quan trắc, có nhật ký. Chỉ mở trong mạng Docker (:8080).")
    topic = om.call("GET", "/topics/name/" + om.q('ioc-redpanda."iot.stations.raw"'), missing_ok=True)
    if partner and topic:
        unlink(("apiEndpoint", partner), ("topic", topic))
        link(("apiEndpoint", partner), ("apiEndpoint", proxy), "Gateway gọi API đối tác.")
        link(("apiEndpoint", proxy), ("topic", topic), "ioc-iot-poller lấy qua gateway rồi đẩy JSON gốc.")
    endpoint("video", f"{BASE}/video/", "GET",
             "HLS từ MediaMTX cho 9 camera. Video không vào lakehouse nên không có lineage dữ liệu.")
    print("gateway: 5 endpoint, lineage file/IoT đã đi qua cổng")


if __name__ == "__main__":
    main()
