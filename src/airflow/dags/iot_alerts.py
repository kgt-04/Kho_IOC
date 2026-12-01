"""Airflow DAG iot_alerts: cảnh báo trạm quan trắc IoT, thay 8 alert Grafana (chu kỳ 5 phút).

Đọc TimescaleDB IoT bằng role chỉ-đọc `reader` (IOT_DATABASE_URL), chạy 8 luật trong iot_alert_rules.py, giữ trạng thái ở
Airflow Variable `iot_alerts_state` để KHÔNG báo lại khi trạng thái không đổi và báo KHÔI PHỤC khi hết vi phạm.
Báo = ghi log (WARNING 'IOT_ALERT {json}') + POST ALERT_WEBHOOK_URL nếu có.
Chạy tay: docker exec ioc-airflow airflow dags trigger iot_alerts
"""
import json
import logging
import os
from datetime import datetime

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


def check_alerts():
    try:
        state = json.loads(Variable.get(STATE_KEY, default="{}"))
    except (ValueError, TypeError):
        state = {}
    new, events, errors = evaluate(RULES, _run_sql, state)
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
