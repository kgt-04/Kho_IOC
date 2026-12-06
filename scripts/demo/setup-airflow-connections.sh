#!/usr/bin/env bash
# Tạo (một lần) Airflow Connection `cdc_ioc_demo` cho DAG demo_c_cdc: trỏ thẳng ioc_laocai bằng role ioc_cdc_demo
# (quyền ghi CHỈ dùng cho demo). Mật khẩu lấy từ .env, lưu mã hóa trong metadata Airflow, không in ra màn hình.
# Chạy scripts/tools/setup-cdc-ioc-laocai.sh trước. Không cần khởi động lại container.
set -euo pipefail
cd "$(dirname "$0")/../.."
set -a; . ./.env; set +a
for c in cdc_sandbox cdc_ioc_demo; do docker exec ioc-airflow airflow connections delete "$c" >/dev/null 2>&1 || true; done
P="$IOC_CDC_DEMO_PASSWORD" docker exec -e P ioc-airflow sh -c \
  'airflow connections add cdc_ioc_demo --conn-type postgres --conn-host postgres --conn-port 5432 --conn-login ioc_cdc_demo --conn-password "$P" --conn-schema ioc_laocai' >/dev/null 2>&1
echo "Đã tạo connection cdc_ioc_demo"
