"""Airflow DAG connect_watchdog (5 phút): tự phục hồi task Kafka Connect bị FAILED (vd khi dwh-postgres khởi động lại làm mất
kết nối catalog Iceberg) và báo cảnh báo critical `connect-task-failed` lên trang HTML IoT (/api/alerts).

Mỗi lần: GET kafka-connect/connectors?expand=status -> task FAILED thì POST /connectors/<tên>/tasks/<id>/restart, tối đa
CONNECT_WATCHDOG_MAX_RESTARTS (mặc định 3) lần liên tiếp rồi dừng restart nhưng GIỮ cảnh báo FIRING đến khi hết lỗi (RESOLVED).
Không đụng connector RUNNING/PAUSED. Ghi DB lỗi -> task lỗi TRƯỚC khi restart/lưu Variable (lần sau tính lại, không mất sự kiện).
Logic máy trạng thái: connect_watchdog_logic.py. Chạy tay: docker exec ioc-airflow airflow dags trigger connect_watchdog
"""
import json
import logging
import os
from datetime import datetime, timedelta, timezone

from airflow.providers.standard.operators.python import PythonOperator
from airflow.sdk import DAG, Variable

import connect_watchdog_logic as w
from iot_alert_rules import notify

log = logging.getLogger(__name__)
STATE_KEY = "connect_watchdog_state"
CONNECT_URL = os.environ.get("CONNECT_URL", "http://kafka-connect:8083")


def watch():
    try:
        state = json.loads(Variable.get(STATE_KEY, default="{}"))
    except (ValueError, TypeError):
        state = {}
    now = datetime.now(timezone.utc)
    statuses = w.fetch_statuses(CONNECT_URL)  # Connect không trả lời -> task lỗi (retry nhẹ), không báo RESOLVED giả
    to_restart = []
    new, events = w.step(statuses, state, lambda n, t: to_restart.append((n, t)), now)
    # Việc chính (tự khởi động lại connector FAILED) KHÔNG được phụ thuộc DB cảnh báo IoT: restart trước, ghi cảnh báo sau.
    for name, tid in to_restart:
        try:
            w.restart_connector_failed(CONNECT_URL, name) if tid is None else w.restart_task(CONNECT_URL, name, tid)
        except Exception as e:  # noqa: BLE001 - lần sau thử tiếp (đã tính vào bộ đếm)
            log.error("Restart %s/%s lỗi: %s", name, tid, e)
    try:
        w.persist(events, new["firing"], now)
    except Exception as e:  # noqa: BLE001 - DB IoT chưa dựng/lỗi: KHÔNG lưu state để lần sau phát lại sự kiện, tránh báo RESOLVED giả
        log.error("Không ghi được cảnh báo vào DB IoT (%s); giữ nguyên state, lần sau thử lại", e)
        return
    notify(events)
    Variable.set(STATE_KEY, json.dumps(new))
    log.info("connect_watchdog: %d connector, %d FAILED, %d restart, %d sự kiện", len(statuses), len(new["firing"]),
             len(to_restart), len(events))


with DAG(dag_id="connect_watchdog", schedule="*/5 * * * *", start_date=datetime(2026, 12, 1), catchup=False, max_active_runs=1,
         default_args={"retries": 1, "retry_delay": timedelta(seconds=30)}, tags=["cdc", "alert"]):
    PythonOperator(task_id="watch", python_callable=watch)
