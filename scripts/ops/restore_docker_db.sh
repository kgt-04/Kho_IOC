#!/usr/bin/env bash
# ==============================================================================
# Script: restore_docker_db.sh
# Purpose: Restore IOC Lao Cai dump into local Docker PostgreSQL 18 container
# ==============================================================================
set -euo pipefail

CONTAINER_NAME="${CONTAINER_NAME:-ioc-laocai-pg18}"
PG_USER="${POSTGRES_USER:-postgres}"
DEV_ROLE_PASSWORD="${DEV_ROLE_PASSWORD:-postgres}"

echo "============================================================"
echo "     RESTORE IOC LAO CAI -> DOCKER POSTGRES 18 ($CONTAINER_NAME)"
echo "============================================================"

# 1. Ensure container is running and healthy
echo "==> [1/5] Checking container health..."
docker exec "$CONTAINER_NAME" pg_isready -U "$PG_USER"

# 2. Apply roles (ignore 'role postgres already exists')
echo "==> [2/5] Creating PostgreSQL roles from /backups/vai-tro.sql..."
docker exec -i "$CONTAINER_NAME" psql -U "$PG_USER" -d postgres -f /backups/vai-tro.sql || true

# 3. Set local dev passwords for key roles
echo "==> [3/5] Setting local dev passwords for postgres, ioc_app, ioc_migrate, ioc_kho_ro..."
docker exec -i "$CONTAINER_NAME" psql -U "$PG_USER" -d postgres -c "
ALTER ROLE postgres WITH PASSWORD '$DEV_ROLE_PASSWORD';
ALTER ROLE ioc_app WITH PASSWORD '$DEV_ROLE_PASSWORD';
ALTER ROLE ioc_migrate WITH PASSWORD '$DEV_ROLE_PASSWORD';
ALTER ROLE ioc_kho_ro WITH PASSWORD '$DEV_ROLE_PASSWORD';
"

# 4. Restore database dump
echo "==> [4/5] Restoring /backups/ioc_laocai.dump (this may take 30-90s)..."
docker exec -i "$CONTAINER_NAME" pg_restore -U "$PG_USER" -d postgres --clean --if-exists --create /backups/ioc_laocai.dump || {
    echo "[WARN] pg_restore exited with non-zero (often benign warnings on clean/drop). Verifying database..."
}

# 5. Run post-restore UAT sanitization
echo "==> [5/5] Running post-restore sanitization on ioc_laocai..."
docker exec -i "$CONTAINER_NAME" psql -U "$PG_USER" -d ioc_laocai -f /scripts/ops/post_restore_sanitize.sql

echo "============================================================"
echo "  RESTORE COMPLETE! Verify counts below:"
echo "============================================================"
docker exec -i "$CONTAINER_NAME" psql -U "$PG_USER" -d ioc_laocai -c '
SELECT
  (SELECT count(*) FROM information_schema.tables WHERE table_type = '\''BASE TABLE'\'' AND table_schema NOT IN ('\''pg_catalog'\'','\''information_schema'\'')) AS total_tables,
  (SELECT count(*) FROM public."AspNetUsers") AS aspnet_users,
  (SELECT count(*) FROM public.org_unit) AS org_units,
  (SELECT count(*) FROM public.report_form) AS report_forms,
  (SELECT count(*) FROM public.report_sheet) AS report_sheets,
  (SELECT count(*) FROM public.report_cell) AS report_cells;
'
