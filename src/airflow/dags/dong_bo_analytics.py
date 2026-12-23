"""DAG dong_bo_analytics: đồng bộ TĂNG DẦN dữ liệu theo dõi từ analytics.laocai.gov.vn (xem src/data_loader/analytics_sync, docs/guides/dong-bo-analytics-va-api-du-lieu.md).

Lịch: 09:30 và 17:00 hằng ngày (09:30 = sau khi dán token mới lúc 9h sáng) (giờ VN; đổi bằng biến SYNC_CRON). Mỗi lần chỉ 1 lời gọi/CSDL để so dấu vân tay; không đổi thì chỉ ghi nhật ký; có đổi mới tải bảng
và ghi phần thay đổi vào raw.ext_sync__* và bản xuất cho API /data/v1/. Lúc 09:30 (SYNC_VERIFY_HOUR) chạy chế độ verify (tải đủ các bảng và so nội dung từng dòng).
Các nhóm trong watchlist.json đặt "keep_deleted": false nên lakehouse CHỈ GIỮ BẢN MỚI NHẤT (dòng bị bỏ/sửa ở nguồn bị xóa hẳn).
Token do người dùng dán ở cổng quản trị gateway (tab Đồng bộ). Token hết hạn -> task LỖI có thông báo rõ (mã thoát 3) để cảnh báo.
Chạy tay: docker exec ioc-airflow airflow dags trigger dong_bo_analytics
"""
import os
import subprocess
from datetime import timedelta

from airflow.providers.standard.operators.python import PythonOperator
from airflow.sdk import DAG
from cosmos.operators.local import DbtBuildLocalOperator

from ioc_lakehouse_common import DEFAULT_ARGS, LOADER_DIR, PY_BIN, START, dbt_operator_args


def dong_bo():
    p = subprocess.run([PY_BIN, "-m", "analytics_sync.run", "--mode", "auto"], cwd=LOADER_DIR, capture_output=True, text=True, timeout=1500,
                       env={**os.environ, "TZ": "Asia/Ho_Chi_Minh", "SYNC_VERIFY_HOUR": os.getenv("SYNC_VERIFY_HOUR", "9")})   # tính theo giờ VN
    print(p.stdout[-4000:])
    print(p.stderr[-2000:])
    if p.returncode == 3:
        raise RuntimeError("TOKEN analytics hết hạn hoặc chưa có: vào cổng quản trị gateway > tab Đồng bộ dữ liệu để dán token mới")
    if p.returncode:
        raise RuntimeError("Đồng bộ analytics lỗi, xem log phía trên và tab Đồng bộ dữ liệu ở cổng quản trị")


def dong_goi():
    p = subprocess.run([PY_BIN, "-m", "analytics_sync.dong_goi"], cwd=LOADER_DIR, capture_output=True, text=True, timeout=900,
                       env={**os.environ, "TZ": "Asia/Ho_Chi_Minh"})
    print(p.stdout[-2000:])
    print(p.stderr[-2000:])
    if p.returncode:
        raise RuntimeError("Đóng gói zip lỗi, xem log phía trên")


with DAG(dag_id="dong_bo_analytics", schedule=os.getenv("SYNC_CRON", "30 9,17 * * *"), start_date=START, catchup=False, max_active_runs=1,
         default_args={**DEFAULT_ARGS, "retries": 0}, doc_md=__doc__, tags=["lakehouse", "sync", "analytics"]):
    # Token dán chậm / mạng chập chờn thì thử lại 3 lần cách 20 phút (đồng bộ chạy lại an toàn)
    sync = PythonOperator(task_id="dong_bo", python_callable=dong_bo, retries=3, retry_delay=timedelta(minutes=20))
    # Sau mỗi lần đồng bộ dựng lại silver + mart_dia_ban (chợ, cầu, an toàn thực phẩm) cho dashboard "Địa bàn". Đồng bộ lỗi (hết token...) thì bước này bị bỏ qua.
    # Đóng gói bản xuất (đã bỏ cột cá nhân) thành 1 file zip để gửi tay cho đối tác: data/giao-doi-tac/du-lieu-ioc-lao-cai-moi-nhat.zip
    sync >> PythonOperator(task_id="dong_goi_zip", python_callable=dong_goi)
    sync >> DbtBuildLocalOperator(task_id="silver_va_mart", select="tag:crawl", **dbt_operator_args())
