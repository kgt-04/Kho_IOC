#!/bin/bash
# Khởi động Airflow dev gọn RAM: scheduler + dag-processor (nền) + api-server (UI, tiến trình chính).
# LocalExecutor, không triggerer (không dùng deferrable). Mật khẩu admin lấy từ .env (SimpleAuthManager).
set -eu

# 1) Tài khoản admin (file mật khẩu JSON cho SimpleAuthManager), không in mật khẩu ra log
umask 077
python - <<'PY'
import json, os
path = os.environ["AIRFLOW__CORE__SIMPLE_AUTH_MANAGER_PASSWORDS_FILE"]
json.dump({os.environ["AIRFLOW_ADMIN_USER"]: os.environ["AIRFLOW_ADMIN_PASSWORD"]}, open(path, "w"))
PY

# 2) Metadata DB (idempotent) + manifest dbt để Cosmos dựng task từ từng model
airflow db migrate
(cd "$DBT_PROJECT_DIR" && /opt/venv/bin/dbt parse --quiet) || echo "CẢNH BÁO: dbt parse lỗi, dùng manifest cũ (nếu có)"

# 3) Các thành phần. scheduler/dag-processor tự khởi động lại nếu thoát (vd dwh-postgres bị tạo lại làm mất kết nối DB)
supervise() { while true; do "$@" || true; echo "CẢNH BÁO: '$*' đã thoát, khởi động lại sau 5s"; sleep 5; done; }
supervise airflow scheduler &
supervise airflow dag-processor &
exec airflow api-server --port 8085 --workers 1
