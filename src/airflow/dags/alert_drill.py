"""Airflow DAG alert_drill: diễn tập cảnh báo (chạy tay, không lịch). Cố ý dùng sai mật khẩu Trino -> task lỗi,
thử lại 2 lần (30s) rồi `on_failure_callback` ghi log + POST ALERT_WEBHOOK_URL. Không đụng dữ liệu.

Chạy: docker exec ioc-airflow airflow dags trigger alert_drill   (xem log task `fail_on_purpose` + webhook)
"""
from airflow.sdk import DAG
from cosmos.operators.local import DbtRunOperationLocalOperator

from ioc_lakehouse_common import (DEFAULT_ARGS, EXECUTION_CONFIG, OPERATOR_ARGS, PROFILE_CONFIG, PROJECT_CONFIG, START)

with DAG(dag_id="alert_drill", schedule=None, start_date=START, catchup=False, max_active_runs=1,
         default_args=DEFAULT_ARGS, tags=["lakehouse", "drill"]):
    DbtRunOperationLocalOperator(
        task_id="fail_on_purpose",
        macro_name="gov_setup",
        project_dir=str(PROJECT_CONFIG.dbt_project_path),
        profile_config=PROFILE_CONFIG,
        dbt_executable_path=str(EXECUTION_CONFIG.dbt_executable_path),
        env={"TRINO_DBT_PASSWORD": "mat-khau-sai-co-y"},   # sai mật khẩu -> lỗi xác thực Trino
        **OPERATOR_ARGS,
    )
