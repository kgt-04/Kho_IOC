"""Airflow DAG iot_alerts: cảnh báo trạm quan trắc IoT, thay 8 alert Grafana (chu kỳ 5 phút).

Đọc TimescaleDB IoT bằng role chỉ-đọc `reader` (IOT_DATABASE_URL), chạy 8 luật trong iot_alert_rules.py, giữ trạng thái ở
Airflow Variable `iot_alerts_state` để KHÔNG báo lại khi trạng thái không đổi và báo KHÔI PHỤC khi hết vi phạm.
Báo = LƯU sự kiện + trạng thái hiện tại vào TimescaleDB IoT (bảng alert_events/alert_state, role alert_writer, hiện trên
trang HTML :8800) + ghi log (WARNING 'IOT_ALERT {json}') + POST ALERT_WEBHOOK_URL nếu có (kênh phụ).
Lưu DB lỗi -> task lỗi TRƯỚC khi báo/cập nhật Variable: lần chạy sau tính lại, không mất sự kiện.
Chạy tay: docker exec ioc-airflow airflow dags trigger iot_alerts
"""
import json
import logging
import os
from datetime import datetime, timezone

import psycopg2
from airflow.providers.standard.operators.python import PythonOperator
from airflow.sdk import DAG, Variable

from iot_alert_rules import RULES, evaluate, notify

log = logging.getLogger(__name__)
STATE_KEY = "iot_alerts_state"


def _run_sql(sql):
    with psycopg2.connect(os.environ["IOT_DATABASE_URL"], connect_timeout=10, options="-c statement_timeout=20000") as c:
        c.set_session(readonly=True)
        with c.cursor() as cur:
            cur.execute(sql)
            return cur.fetchall()


def persist(events, state, now):
    """Ghi sự kiện (alert_events) và đồng bộ trạng thái đang FIRING (alert_state) trong 1 giao dịch."""
    firing = {k: v for k, v in state.items() if v.get("firing")}
    ev_at = {(e["rule"], e["station"]): e for e in events if e["status"] == "FIRING"}
    meta = {r["key"]: r for r in RULES}
    with psycopg2.connect(os.environ["IOT_ALERTS_WRITE_URL"], connect_timeout=10) as c, c.cursor() as cur:
        for e in events:
            m = meta[e["rule"]]
            cur.execute("""INSERT INTO alert_events (event_at, status, rule_key, title, severity, station_code, value, threshold, description)
                VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s)""", (e["at"], e["status"], e["rule"], e["title"], e["severity"],
                                                          e["station"], e["value"], e["threshold"], m["desc"]))
        # Chỉ dọn dòng của 8 luật IoT: bảng alert_state dùng chung với connect_watchdog (rule connect-task-failed)
        cur.execute("DELETE FROM alert_state WHERE rule_key = ANY(%s) AND (rule_key || '|' || station_code) <> ALL(%s)",
                    (list(meta), list(firing)))
        for k, v in firing.items():
            rule, station = k.split("|", 1)
            m = meta[rule]
            since = ev_at[(rule, station)]["at"] if (rule, station) in ev_at else v["first_seen"]
            cur.execute("""INSERT INTO alert_state (rule_key, station_code, title, severity, value, threshold, description, firing_since, updated_at)
                VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s)
                ON CONFLICT (rule_key, station_code) DO UPDATE SET value = EXCLUDED.value, threshold = EXCLUDED.threshold,
                title = EXCLUDED.title, severity = EXCLUDED.severity, description = EXCLUDED.description, updated_at = EXCLUDED.updated_at""",
                        (rule, station, m["title"], m["severity"], v["value"], m["threshold"], m["desc"], since, now))


def check_alerts():
    try:
        state = json.loads(Variable.get(STATE_KEY, default="{}"))
    except (ValueError, TypeError):
        state = {}
    now = datetime.now(timezone.utc)
    new, events, errors = evaluate(RULES, _run_sql, state, now)
    persist(events, new, now)
    notify(events)
    for e in errors:  # tương đương execErrState=Error của Grafana: lỗi truy vấn không bị coi là "ổn"
        log.error("IOT_ALERT_QUERY_ERROR %s", json.dumps(e, ensure_ascii=False))
    Variable.set(STATE_KEY, json.dumps(new))
    log.info("iot_alerts: %d luật, %d đang vi phạm, %d sự kiện mới, %d lỗi truy vấn", len(RULES), len(new), len(events), len(errors))
    if errors and len(errors) == len(RULES):
        raise RuntimeError("Mọi truy vấn cảnh báo đều lỗi (kiểm tra iot-db / IOT_DATABASE_URL)")


with DAG(dag_id="iot_alerts", schedule="*/5 * * * *", start_date=datetime(2026, 12, 1), catchup=False, max_active_runs=1,
         default_args={"retries": 0}, tags=["iot", "alert"]):
    PythonOperator(task_id="check_alerts", python_callable=check_alerts)
