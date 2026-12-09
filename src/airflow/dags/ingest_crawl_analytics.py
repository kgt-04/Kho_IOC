"""DAG nap_crawl_analytics (bấm tay): nạp dữ liệu crawler (data/crawl) vào raw rồi dựng silver và mart_dia_ban.

Bước CRAWL chạy ngoài Airflow (scripts/tools/crawl-va-nap.sh trên máy) vì cần token đăng nhập hết hạn sau ~8 giờ.
Silver ATTP đã bỏ cột cá nhân; mart ATTP chỉ có số tổng hợp theo xã, loại hình.
"""
from airflow.providers.standard.operators.bash import BashOperator
from airflow.sdk import DAG
from cosmos.operators.local import DbtBuildLocalOperator

from ioc_lakehouse_common import DEFAULT_ARGS, LOADER_DIR, PY_BIN, START, dbt_operator_args

with DAG(dag_id="nap_crawl_analytics", schedule=None, start_date=START, catchup=False, max_active_runs=1,
         default_args=DEFAULT_ARGS, doc_md=__doc__, tags=["lakehouse", "raw", "crawl"]):
    load = BashOperator(task_id="nap_raw", bash_command=f"cd {LOADER_DIR} && {PY_BIN} load_crawl.py", append_env=True)
    load >> DbtBuildLocalOperator(task_id="silver_va_mart", select="tag:crawl", **dbt_operator_args())
