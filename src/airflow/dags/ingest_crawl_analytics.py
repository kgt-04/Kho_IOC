"""DAG nap_crawl_analytics (bấm tay): nạp dữ liệu crawler đã tải ở data/crawl vào iceberg.raw.ext_analytics__*.

Bước CRAWL chạy ngoài Airflow (scripts/tools/crawl-va-nap.sh trên máy) vì cần token đăng nhập hết hạn sau ~8 giờ.
Chỉ tới tầng raw: có bảng chứa dữ liệu cá nhân, chưa đưa lên silver/mart khi chưa phân loại cột.
"""
from airflow.providers.standard.operators.bash import BashOperator
from airflow.sdk import DAG

from ioc_lakehouse_common import DEFAULT_ARGS, LOADER_DIR, PY_BIN, START

with DAG(dag_id="nap_crawl_analytics", schedule=None, start_date=START, catchup=False, max_active_runs=1,
         default_args=DEFAULT_ARGS, doc_md=__doc__, tags=["lakehouse", "raw", "crawl"]):
    BashOperator(task_id="nap_raw", bash_command=f"cd {LOADER_DIR} && {PY_BIN} load_crawl.py", append_env=True)
