"""DAG bao_loi_db: mỗi sáng 06:00 giờ VN lập báo cáo lỗi chất lượng dữ liệu nguồn DB (trùng, thiếu, lệch mã) theo từng kho.

Chạy sau luồng đêm (raw 02:00 -> core_silver_dwh -> mart_chat_luong_du_lieu). Đọc mart `loi_db_chi_tiet`, ghi
data/outbox/bao-loi/db/<kho>/bao-cao-loi_db_<kho>.xlsx|csv (chỉ giữ bản mới nhất, kho hết lỗi thì xóa báo cáo cũ).
Lỗi file nguồn ngoài do DAG ingest_files_<nguồn> tự báo (task bao_loi_don_vi). Gửi báo cáo: làm thủ công, xem docs/12.
"""
from datetime import datetime, timedelta

from airflow.providers.standard.operators.bash import BashOperator
from airflow.sdk import DAG

from ioc_lakehouse_common import DEFAULT_ARGS, LOADER_DIR, PY_BIN

with DAG(dag_id="bao_loi_db", schedule="0 23 * * *",  # 23:00 UTC = 06:00 giờ VN
         start_date=datetime(2026, 12, 1), catchup=False, max_active_runs=1,
         default_args={**DEFAULT_ARGS, "retries": 1, "retry_delay": timedelta(minutes=10)},
         tags=["chat-luong", "bao-loi"], doc_md=__doc__):
    BashOperator(task_id="bao_loi_db", bash_command=f"cd {LOADER_DIR} && {PY_BIN} bao_loi_don_vi.py --db")