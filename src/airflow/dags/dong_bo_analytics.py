"""DAG dong_bo_analytics: đồng bộ TĂNG DẦN dữ liệu theo dõi từ analytics.laocai.gov.vn (xem src/data_loader/analytics_sync, docs/guides/dong-bo-analytics-va-api-du-lieu.md).

Lịch: mỗi 2 giờ (giờ VN). Mỗi lần chỉ 1 lời gọi/CSDL để so dấu vân tay; không đổi thì chỉ ghi nhật ký; có đổi mới tải bảng và ghi phần thay đổi
vào raw.ext_sync__* và bản xuất cho API /data/v1/. Lúc 02:00 chạy chế độ verify (tải đủ các bảng nhỏ và so nội dung từng dòng).
Token do người dùng dán ở cổng quản trị gateway (tab Đồng bộ). Token hết hạn -> task LỖI có thông báo rõ (mã thoát 3) để cảnh báo.
Chạy tay: docker exec ioc-airflow airflow dags trigger dong_bo_analytics
"""
import os
import subprocess

from airflow.providers.standard.operators.python import PythonOperator
from airflow.sdk import DAG

from ioc_lakehouse_common import DEFAULT_ARGS, LOADER_DIR, PY_BIN, START


def dong_bo():
    p = subprocess.run([PY_BIN, "-m", "analytics_sync.run", "--mode", "auto"], cwd=LOADER_DIR, capture_output=True, text=True, timeout=1500,
                       env={**os.environ, "TZ": "Asia/Ho_Chi_Minh"})   # SYNC_VERIFY_HOUR tính theo giờ VN
    print(p.stdout[-4000:])
    print(p.stderr[-2000:])
    if p.returncode == 3:
        raise RuntimeError("TOKEN analytics hết hạn hoặc chưa có: vào cổng quản trị gateway > tab Đồng bộ dữ liệu để dán token mới")
    if p.returncode:
        raise RuntimeError("Đồng bộ analytics lỗi, xem log phía trên và tab Đồng bộ dữ liệu ở cổng quản trị")


with DAG(dag_id="dong_bo_analytics", schedule=os.getenv("SYNC_CRON", "0 */2 * * *"), start_date=START, catchup=False, max_active_runs=1,
         default_args={**DEFAULT_ARGS, "retries": 0}, doc_md=__doc__, tags=["lakehouse", "sync", "analytics"]):
    PythonOperator(task_id="dong_bo", python_callable=dong_bo)
