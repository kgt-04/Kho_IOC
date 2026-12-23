"""DAG giam_sat_chat_luong (30 phút/lần): kiểm chất lượng mức sản phẩm, lỗi thì DAG ĐỎ và đi qua cảnh báo chung.

Ba phép kiểm (src/data_loader/giam_sat_san_pham.py): lần đối chiếu mới nhất của mỗi bảng phải OK; không có cột cá nhân theo
tên cột ở raw/silver/dwh/mart (bổ sung cho sổ PII); bảng CDC có đối chiếu gần đây. Chỉ SELECT qua Trino, không dùng pool
dbt_heavy nên không tranh slot với luồng nạp.
"""
import os
import subprocess
from datetime import datetime, timedelta

from airflow.providers.standard.operators.python import PythonOperator
from airflow.sdk import DAG

from ioc_lakehouse_common import LOADER_DIR, PY_BIN, alert_on_failure


def kiem_tra():
    p = subprocess.run([PY_BIN, "giam_sat_san_pham.py"], cwd=LOADER_DIR, capture_output=True, text=True, timeout=600, env={**os.environ})
    print(p.stdout[-4000:])
    print(p.stderr[-1500:])
    if p.returncode:
        raise RuntimeError("Giám sát chất lượng: có điểm không đạt, xem các dòng [LỖI] ở log")


with DAG(dag_id="giam_sat_chat_luong", schedule="*/30 * * * *", start_date=datetime(2026, 12, 1), catchup=False, max_active_runs=1,
         default_args={"retries": 0, "execution_timeout": timedelta(minutes=10), "on_failure_callback": alert_on_failure},
         tags=["giam-sat"], doc_md=__doc__):
    PythonOperator(task_id="kiem_tra", python_callable=kiem_tra)
