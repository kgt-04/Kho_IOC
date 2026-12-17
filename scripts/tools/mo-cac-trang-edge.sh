#!/usr/bin/env bash
# Dựng stack (đủ profile) rồi mở mọi trang quản lý trên Edge của Windows và tự đăng nhập bằng mật khẩu trong .env.
#   bash scripts/tools/mo-cac-trang-edge.sh            # --no-up: chỉ mở trang, không đụng container
# Dùng một cửa sổ Edge riêng (hồ sơ ioc-edge), vì Edge không cho điều khiển hồ sơ đang dùng hằng ngày. Cửa sổ này mở cổng
# điều khiển 127.0.0.1:9333 trên Windows: dùng xong thì đóng. Mật khẩu chuyển qua biến môi trường, không in ra, không ghi file.
set -euo pipefail
cd "$(dirname "$0")/../.."
[ "${1:-}" = --no-up ] || docker compose --profile lakehouse --profile orchestration --profile bi --profile cdc \
  --profile iot --profile governance --profile backup up -d --no-recreate 2>&1 | grep -vE "Running|Healthy|Waiting" | tail -8 || true   # --no-recreate: không tạo lại container đang chạy (vd catalog ioc-dwh-pg giữa lúc pipeline chạy)
if ! pgrep -f "python3 -m web.serve[r]" >/dev/null; then   # chuyển hướng cả khối: tiến trình nền không được giữ ống output của script
  (cd src/analytics_crawler && exec setsid nohup python3 -m web.server) >/tmp/crawler-ui.log 2>&1 </dev/null &
fi

echo "đợi các dịch vụ sẵn sàng..."
for u in http://127.0.0.1:8088/health http://127.0.0.1:8085/api/v2/monitor/health http://127.0.0.1:8585 https://127.0.0.1:8443/v1/info http://127.0.0.1:8765; do
  timeout 240 bash -c "until curl -sk -m 5 -o /dev/null -f '$u' || [ \"\$(curl -sk -m 5 -o /dev/null -w '%{http_code}' '$u')\" = 401 ]; do sleep 3; done" \
    || echo "  chưa sẵn sàng: $u"
done

set -a; . ./.env; set +a
export IOC_SPKI=$(echo | openssl s_client -connect 127.0.0.1:8443 2>/dev/null | openssl x509 -pubkey -noout \
  | openssl pkey -pubin -outform der | openssl dgst -sha256 -binary | base64)   # chỉ tin đúng chứng chỉ tự ký của Trino
export IOC_LOGINS=$(python3 - <<'PY'
import json, os
E = os.environ.get
s = lambda name, url, user=None, pw=None, after=None: {"name": name, "url": url, "user": user if pw else None, "pass": pw, "after": after}
print(json.dumps([
    s("Superset", "http://127.0.0.1:8088/login/", "admin", E("SUPERSET_ADMIN_PASSWORD"), "http://127.0.0.1:8088/dashboard/list/"),
    s("Airflow", "http://127.0.0.1:8085/", E("AIRFLOW_ADMIN_USER", "admin"), E("AIRFLOW_ADMIN_PASSWORD")),
    s("OpenMetadata", "http://127.0.0.1:8585/", "admin@open-metadata.org", E("OM_ADMIN_PASSWORD") or "admin"),
    s("Trino", "https://127.0.0.1:8443/ui/", "admin", E("TRINO_ADMIN_PASSWORD")),
    s("SeaweedFS", "http://127.0.0.1:12535/", "admin", E("S3_UI_ADMIN_PASSWORD")),
    s("Trang tinh trang", "http://127.0.0.1:8090/trang-thai/"),
    s("Crawler", "http://127.0.0.1:8765/"),
    s("IoT viewer", "http://127.0.0.1:8800/"),
]))
PY
)
export WSLENV=IOC_LOGINS:IOC_SPKI
timeout 280 /mnt/c/WINDOWS/System32/WindowsPowerShell/v1.0/powershell.exe -NoProfile -Command - < scripts/tools/mo-cac-trang-edge.ps1
