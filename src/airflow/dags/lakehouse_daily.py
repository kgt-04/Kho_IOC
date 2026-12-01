"""Airflow DAG lakehouse_daily: toàn bộ pipeline dbt (raw -> silver -> dwh -> dq -> mart) lúc 02:00 giờ VN.

Cosmos dựng mỗi model/seed thành 1 task; sau mỗi model có test thì chạy test của nó (TestBehavior.AFTER_EACH):
test fail chặn các model phía sau = kiểm tra chất lượng từng bước (tương đương `dbt build`).
"""
import os

from cosmos import DbtDag, RenderConfig
from cosmos.constants import LoadMode, TestBehavior

from ioc_lakehouse_common import (DEFAULT_ARGS, EXECUTION_CONFIG, OPERATOR_ARGS, PROFILE_CONFIG, PROJECT_CONFIG, START, TZ)

lakehouse_daily = DbtDag(
    dag_id="lakehouse_daily",
    project_config=PROJECT_CONFIG,
    profile_config=PROFILE_CONFIG,
    execution_config=EXECUTION_CONFIG,
    render_config=RenderConfig(load_method=LoadMode.DBT_MANIFEST, test_behavior=TestBehavior.AFTER_EACH),
    operator_args=OPERATOR_ARGS,
    schedule=os.getenv("LAKEHOUSE_CRON", "0 2 * * *"),
    start_date=START,
    catchup=False,
    max_active_runs=1,          # RAM dev: không chạy chồng
    default_args=DEFAULT_ARGS,
    tags=["lakehouse", "dbt"],
)
