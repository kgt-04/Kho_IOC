"""Các hàm thu thập cho DAG trang_thai_he_thong. Chỉ ĐỌC; mỗi khối lỗi riêng, không làm hỏng khối khác.

Nguồn: REST API Airflow, TimescaleDB IoT (role đọc), Kafka Connect REST, Trino gov.run_log
(qua venv dbt, giống demo_flows_common). Không đọc/ghi mật khẩu vào kết quả.
"""
import json
import os
import re
import subprocess
import urllib.request

import psycopg2

from ioc_lakehouse_common import PY_BIN

CONNECT_URL = os.environ.get("CONNECT_URL", "http://kafka-connect:8083")
# Ngưỡng "quá cũ" (giờ) theo lịch: lịch 5 phút -> 0,25 giờ; lịch ngày -> 26 giờ; không lịch (Asset/tay) -> không đặt.
STALE_HOURS = {"*/5 * * * *": 0.25, "0 2 * * *": 26, "30 3 * * *": 26}

TEST_SQL = """
select node_id, status, logged_at from (
  select node_id, status, logged_at, row_number() over (partition by node_id order by logged_at desc) rn
  from iceberg.gov.run_log where resource_type = 'test' and logged_at > current_timestamp - interval '14' day) where rn = 1"""

TRINO_SNIPPET = """
import json, os, sys, trino
c = trino.dbapi.connect(host=os.environ.get("TRINO_HOST", "trino"), port=int(os.environ.get("TRINO_PORT", "8443")),
    user="dbt", http_scheme="https", auth=trino.auth.BasicAuthentication("dbt", os.environ["TRINO_DBT_PASSWORD"]),
    verify=os.environ.get("TRINO_CERT", "/certs/trino-cert.pem"))
cur = c.cursor(); cur.execute(sys.argv[1]); print(json.dumps(cur.fetchall(), default=str))
"""


def iso(v):
    return v.isoformat() if v else None


def _api():
    """Gọi REST API Airflow (task Airflow 3 không được đọc DB metadata trực tiếp). Đăng nhập bằng tài khoản admin trong env."""
    base = os.environ["AIRFLOW__CORE__EXECUTION_API_SERVER_URL"].split("/execution")[0]
    body = json.dumps({"username": os.environ["AIRFLOW_ADMIN_USER"], "password": os.environ["AIRFLOW_ADMIN_PASSWORD"]}).encode()
    with urllib.request.urlopen(urllib.request.Request(base + "/auth/token", data=body, headers={"Content-Type": "application/json"}), timeout=10) as r:
        token = json.loads(r.read())["access_token"]

    def get(path):
        with urllib.request.urlopen(urllib.request.Request(base + path, headers={"Authorization": "Bearer " + token}), timeout=20) as r:
            return json.loads(r.read())
    return get


def airflow_dbs():
    get = _api()
    running = {}
    for r in get("/api/v2/dags/~/dagRuns?state=running&limit=200")["dag_runs"]:
        running[r["dag_id"]] = running.get(r["dag_id"], 0) + 1
    out = []
    for d in get("/api/v2/dags?limit=200")["dags"]:
        if d["is_stale"]:
            continue
        q = f"/api/v2/dags/{d['dag_id']}/dagRuns?limit=1&order_by=-start_date&state="
        last = (get(q + "success&state=failed")["dag_runs"] or [{}])[0]
        ok = (get(q + "success")["dag_runs"] or [{}])[0]
        lich = d.get("timetable_summary") or ""
        out.append({"dag": d["dag_id"], "tam_dung": d["is_paused"], "lich": lich, "lan_cuoi": last.get("state"),
                    "bat_dau": last.get("start_date"), "ket_thuc": last.get("end_date"), "thanh_cong_cuoi": ok.get("end_date"),
                    "dang_chay": running.get(d["dag_id"], 0), "qua_han_gio": STALE_HOURS.get(lich)})
    return sorted(out, key=lambda x: x["dag"])


def freshness(dags):
    """Độ tươi: lần chạy thành công gần nhất của DAG raw / core / mart (ngưỡng 26 giờ = lịch ngày + dự phòng)."""
    def pick(prefix, group):
        return [{"nhom": group, "ten": d["dag"].removeprefix(prefix), "luc": d["thanh_cong_cuoi"], "nguong_gio": 26}
                for d in dags if d["dag"].startswith(prefix)]
    core = [{"nhom": "Kho chuẩn hóa (silver/dwh)", "ten": "core_silver_dwh", "luc": d["thanh_cong_cuoi"], "nguong_gio": 30}
            for d in dags if d["dag"] == "core_silver_dwh"]
    return pick("ingest_raw_", "Nạp raw theo nguồn") + core + pick("mart_", "Mart (số liệu dashboard)")


def iot():
    with psycopg2.connect(os.environ["IOT_DATABASE_URL"], connect_timeout=10, options="-c statement_timeout=15000") as c, \
            c.cursor() as cur:
        cur.execute("select last_success_at, last_error, cycles_failed from poller_heartbeat order by id limit 1")
        hb = cur.fetchone() or (None, None, None)
        cur.execute("select max(measured_at) from latest_measurements")
        newest = cur.fetchone()[0]
        cur.execute("select rule_key, station_code, title, severity, value, firing_since from alert_state order by firing_since")
        alerts = [{"nguon": "Connect" if r[0].startswith("connect") else "IoT", "luat": r[0], "tram": r[1], "tieu_de": r[2],
                   "muc": r[3], "gia_tri": r[4], "tu_luc": iso(r[5])} for r in cur.fetchall()]
    return {"poller_thanh_cong_cuoi": iso(hb[0]), "poller_loi": (hb[1] or "")[:120], "ban_tin_moi_nhat": iso(newest)}, alerts


def connect():
    req = urllib.request.Request(f"{CONNECT_URL}/connectors?expand=status")
    with urllib.request.urlopen(req, timeout=10) as r:
        data = json.loads(r.read())
    out = []
    for name, v in sorted(data.items()):
        st = v["status"]
        tasks = [t["state"] for t in st.get("tasks", [])]
        out.append({"ten": name, "trang_thai": st["connector"]["state"], "tac_vu": tasks})
    return out


def tests():
    r = subprocess.run([PY_BIN, "-c", TRINO_SNIPPET, TEST_SQL], capture_output=True, text=True, timeout=90)
    if r.returncode != 0:
        raise RuntimeError("Trino lỗi: " + r.stderr.strip()[-200:])
    rows = json.loads(r.stdout.strip().splitlines()[-1])
    count = {"pass": 0, "warn": 0, "fail": 0, "error": 0}
    bad = []
    for node, status, at in rows:
        key = "pass" if status in ("pass", "success") else status if status in count else "error"
        count[key] += 1
        if key != "pass":
            bad.append({"test": re.sub(r"\.[0-9a-f]{10}$", "", node.removeprefix("test.ioc_lakehouse.")), "ket_qua": key})
    return {"tong": len(rows), **count, "loi": sorted(bad, key=lambda b: b["test"]),
            "ghi_luc": max((x[2] for x in rows), default=None)}
