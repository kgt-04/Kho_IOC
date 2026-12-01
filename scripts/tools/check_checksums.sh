#!/usr/bin/env bash
# ==============================================================================
# Script: check_checksums.sh
# Purpose: Verify integrity of all dump files using SHA256SUMS
# ==============================================================================
set -euo pipefail

BACKUP_DIR="${1:-backups/ioc-uat-20261126}"

if [ ! -d "$BACKUP_DIR" ]; then
    echo "[ERROR] Backup directory '$BACKUP_DIR' does not exist."
    exit 1
fi

echo "==> Verifying SHA256 checksums in '$BACKUP_DIR'..."
(cd "$BACKUP_DIR" && sha256sum -c SHA256SUMS)
echo "==> All files passed checksum verification successfully!"
