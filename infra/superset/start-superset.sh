#!/bin/bash
# Khởi động Superset: nâng cấp metadata DB, tạo admin (idempotent), chạy gunicorn nhẹ (1 worker, 4 thread).
set -euo pipefail
superset db upgrade
superset fab create-admin --username admin --firstname IOC --lastname Admin \
  --email admin@ioc-dwh.example.com --password "$SUPERSET_ADMIN_PASSWORD" >/dev/null 2>&1 || true
superset init
exec gunicorn --bind 0.0.0.0:8088 --workers 1 --worker-class gthread --threads 6 --timeout 120 \
  --limit-request-line 0 --limit-request-field_size 0 \
  "superset.app:create_app()"
