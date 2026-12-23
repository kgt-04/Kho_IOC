"""DAG airflow_db_clean (retention metadata Airflow): Chủ nhật 04:30 giờ VN, xóa lịch sử chạy cũ khỏi DB Airflow.

Các DAG 5 phút/lần (connect_watchdog, iot_alerts, cdc_slot_watchdog, trang_thai_he_thong) tạo ~1.150 lượt chạy mỗi ngày;
không dọn thì bảng dag_run/task_instance/xcom/log phình mãi. Giữ AIRFLOW_DB_KEEP_DAYS ngày (mặc định 30), không lưu bản
lưu trữ (--skip-archive) vì lịch sử chạy không phải dữ liệu nghiệp vụ. Chỉ đụng DB metadata của Airflow, không đụng lakehouse.
"""
import os
from datetime import datetime, timedelta

from airflow.providers.standard.operators.bash import BashOperator
from airflow.sdk import DAG

KEEP_DAYS = int(os.getenv("AIRFLOW_DB_KEEP_DAYS", "30"))

with DAG(dag_id="airflow_db_clean", schedule=os.getenv("AIRFLOW_DB_CLEAN_CRON", "30 21 * * 6"),  # 21:30 UTC thứ Bảy = 04:30 CN giờ VN
         start_date=datetime(2026, 12, 1), catchup=False, max_active_runs=1,
         default_args={"retries": 1, "retry_delay": timedelta(minutes=5), "execution_timeout": timedelta(minutes=30)},
         tags=["bao-tri"], doc_md=__doc__):
    BashOperator(
        task_id="airflow_db_clean",
        bash_command=f'airflow db clean --clean-before-timestamp "$(date -u -d \'-{KEEP_DAYS} days\' +%Y-%m-%d)" --skip-archive --yes',
    )
