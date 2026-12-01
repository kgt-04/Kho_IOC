#!/usr/bin/env bash
# ==============================================================================
# Script: restore_uat_db.sh
# Purpose: Guide / automate PostgreSQL restore for IOC Lao Cai UAT
# ==============================================================================
set -euo pipefail

BACKUP_DIR="${1:-backups/ioc-uat-20261126}"
PG_HOST="${PG_HOST:-localhost}"
PG_PORT="${PG_PORT:-5433}"
PG_USER="${PG_USER:-postgres}"
PG_DB="${PG_DB:-postgres}"

echo "============================================================"
echo "          IOC LAO CAI UAT DATABASE RESTORE SCRIPT           "
echo "============================================================"
echo "Host:     $PG_HOST:$PG_PORT"
echo "User:     $PG_USER"
echo "Database: $PG_DB"
echo "Backups:  $BACKUP_DIR"
echo "============================================================"

# Step 1: Verify checksums
echo "==> [Step 1/5] Verifying backup checksums..."
(cd "$BACKUP_DIR" && sha256sum -c SHA256SUMS)

# Step 2: Apply roles
echo "==> [Step 2/5] Applying database roles from vai-tro.sql..."
psql -h "$PG_HOST" -p "$PG_PORT" -U "$PG_USER" -d "$PG_DB" -f "$BACKUP_DIR/vai-tro.sql" || {
    echo "[WARN] If 'role postgres already exists' appeared, this can be safely ignored."
}

# Step 3: Restore Database Dump
echo "==> [Step 3/5] Restoring database schema and data from ioc_laocai.dump..."
pg_restore -h "$PG_HOST" -p "$PG_PORT" -U "$PG_USER" -d "$PG_DB" --clean --if-exists --create "$BACKUP_DIR/ioc_laocai.dump"

# Step 4: Run post-restore sanitization
echo "==> [Step 4/5] Running post-restore security sanitization..."
psql -h "$PG_HOST" -p "$PG_PORT" -U "$PG_USER" -d "$PG_DB" -f "scripts/ops/post_restore_sanitize.sql"

# Step 5: Reminder for volumes
echo "==> [Step 5/5] Database restore complete!"
echo "------------------------------------------------------------"
echo "IMPORTANT NEXT STEPS:"
echo "1. Set passwords for roles to match UAT connection string:"
echo "   ALTER ROLE ioc_app PASSWORD '<new_password>';"
echo "   ALTER ROLE ioc_migrate PASSWORD '<new_password>';"
echo "2. Extract storage and keys volumes:"
echo "   tar -xzpf $BACKUP_DIR/tep.tgz --numeric-owner -C <ioc-api-tep_volume_dir>"
echo "   tar -xzpf $BACKUP_DIR/khoa-giai-ma.tgz --numeric-owner -C <ioc-api-keys_volume_dir>"
echo "3. Ensure OrgSync__Enabled=false in your application environment."
echo "============================================================"
