#!/usr/bin/env python3
"""Đưa DAG Airflow vào OpenMetadata (pipeline service ioc-airflow): task, phụ thuộc, mô tả, trạng thái các run gần nhất.
ĐÂY là nơi DUY NHẤT ghi mô tả pipeline ioc-airflow (soạn bởi om-pipeline-description.py + infra/openmetadata/dag-descriptions.yaml).

  set -a; . ./.env; set +a; python3 scripts/tools/om-sync-airflow.py     (chỉ ĐỌC Airflow, không trigger; --check-busy: chỉ kiểm pipeline đang chạy)

Thay cho connector Airflow của OpenMetadata (bắt buộc cài apache-airflow 3.3.2 vào ingestion; server là 3.4.0).
Biến: AIRFLOW_ADMIN_PASSWORD (bắt buộc), AIRFLOW_ADMIN_USER, AIRFLOW_PORT, OM_AIRFLOW_RUNS (mặc định 5).
"""
import datetime as dt
import importlib
import json
import os
import sys
import urllib.parse
import urllib.request

sys.dont_write_bytecode = True
om = importlib.import_module("om-api-client")
desc = importlib.import_module("om-pipeline-description")  # MỘT nơi soạn mô tả pipeline (mô tả + mô tả task)

URL = f"http://127.0.0.1:{os.getenv('AIRFLOW_PORT') or 8085}"
RUNS = int(os.getenv("OM_AIRFLOW_RUNS", "5"))
SERVICE = "ioc-airflow"
BUSY_PREFIXES = ("ingest_raw_", "core_", "mart_", "lakehouse_daily", "demo_")
STATE = {"success": "Successful", "failed": "Failed", "upstream_failed": "Failed", "skipped": "Skipped"}
token = ""


def af(path, body=None):
    headers = {"Content-Type": "application/json"}
    if token:
        headers["Authorization"] = f"Bearer {token}"
    req = urllib.request.Request(URL + path, headers=headers,
                                 data=None if body is None else json.dumps(body).encode())
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.loads(r.read())


def millis(value):
    return int(dt.datetime.fromisoformat(value.replace("Z", "+00:00")).timestamp() * 1000) if value else None


def sync(dag):
    dag_id = dag["dag_id"]
    tasks = af(f"/api/v2/dags/{dag_id}/tasks")["tasks"]
    details = af(f"/api/v2/dags/{dag_id}/details")
    old = om.call("GET", f"/pipelines/name/{om.q(f'{SERVICE}.{dag_id}')}?fields=tasks", missing_ok=True) or {}
    old_tasks = {t["name"]: t.get("description") for t in old.get("tasks") or []}
    task_text = desc.task_descriptions(dag_id, tasks)
    om.call("PUT", "/pipelines", {
        "name": dag_id, "service": SERVICE, "sourceUrl": f"{URL}/dags/{dag_id}",
        "description": desc.merge(old.get("description"), desc.build(dag_id, details, tasks)),
        "tasks": [{"name": t["task_id"], "taskType": t.get("operator_name") or "task",
                   "description": desc.keep_task_text(old_tasks.get(t["task_id"]), task_text[t["task_id"]]),
                   "downstreamTasks": t.get("downstream_task_ids") or [],
                   "sourceUrl": f"{URL}/dags/{dag_id}/tasks/{t['task_id']}"} for t in tasks]})
    known = {t["task_id"] for t in tasks}
    runs = af(f"/api/v2/dags/{dag_id}/dagRuns?limit={RUNS}&order_by=-run_after")["dag_runs"]
    for run in reversed(runs):
        stamp = millis(run.get("start_date") or run.get("run_after"))
        run_id = urllib.parse.quote(run["dag_run_id"], safe="")
        instances = af(f"/api/v2/dags/{dag_id}/dagRuns/{run_id}/taskInstances?limit=100")["task_instances"]
        statuses = {i["task_id"]: {"name": i["task_id"], "executionStatus": STATE.get(i.get("state"), "Pending"),
                                   "startTime": millis(i.get("start_date")), "endTime": millis(i.get("end_date"))}
                    for i in instances if i["task_id"] in known}
        om.call("PUT", f"/pipelines/{om.q(f'{SERVICE}.{dag_id}')}/status", {
            "timestamp": stamp, "executionStatus": STATE.get(run["state"], "Pending"),
            "taskStatus": list(statuses.values())})
    return len(tasks), [r["state"] for r in runs]


def login():
    global token
    token = af("/auth/token", {"username": os.getenv("AIRFLOW_ADMIN_USER") or "admin",
                               "password": os.environ["AIRFLOW_ADMIN_PASSWORD"]})["access_token"]


def busy():
    """Run raw/core/mart/demo đang chạy hoặc chờ chạy."""
    runs = af("/api/v2/dags/~/dagRuns?state=running&state=queued&limit=100")["dag_runs"]
    return sorted({r["dag_id"] for r in runs if r["dag_id"].startswith(BUSY_PREFIXES)})


def main():
    login()
    if "--check-busy" in sys.argv:  # mã thoát 3 = pipeline đang chạy
        running = busy()
        if running:
            print("Pipeline đang chạy:", ", ".join(running))
            sys.exit(3)
        return
    om.call("PUT", "/services/pipelineServices", {
        "name": SERVICE, "serviceType": "CustomPipeline", "connection": {"config": {"type": "CustomPipeline"}},
        "description": "Airflow 3.4 của lakehouse; đồng bộ bằng scripts/tools/om-sync-airflow.py (ảnh chụp, không realtime)."})
    dags = af("/api/v2/dags?limit=100&exclude_stale=true")["dags"]
    states = {}
    for dag in dags:
        n, runs = sync(dag)
        for s in runs:
            states[s] = states.get(s, 0) + 1
        print(f"{dag['dag_id']:30} task={n:3} run={len(runs)} mới nhất={runs[0] if runs else '-'}")
    stored = om.listing(f"/pipelines?service={SERVICE}")
    print(f"DAG Airflow={len(dags)}, pipeline trong OM={len(stored)}, run đã nạp theo trạng thái: {states}")


if __name__ == "__main__":
    main()
