#!/usr/bin/env bash
# Tạo role + DB `openmetadata` trong ioc-dwh-pg (idempotent). Mật khẩu lấy từ .env, không in ra.
set -euo pipefail
cd "$(dirname "$0")/../.."
set -a; . ./.env; set +a
psql_() { docker exec -i ioc-dwh-pg psql -U dwh -d ioc_dwh -v ON_ERROR_STOP=1 -q "$@"; }
psql_ -v pw="$OM_PG_PASSWORD" <<'SQL'
SELECT format('CREATE ROLE openmetadata LOGIN PASSWORD %L', :'pw') WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='openmetadata')\gexec
ALTER ROLE openmetadata PASSWORD :'pw';
SELECT 'CREATE DATABASE openmetadata OWNER openmetadata' WHERE NOT EXISTS (SELECT 1 FROM pg_database WHERE datname='openmetadata')\gexec
SQL
echo "OK: role/DB openmetadata sẵn sàng"
