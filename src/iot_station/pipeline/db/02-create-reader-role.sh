#!/bin/sh
# Chạy tự động sau init.sql ở lần khởi tạo đầu. READER_PASSWORD lấy từ env của container db.
set -e
psql -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$POSTGRES_DB" -v pw="$READER_PASSWORD" -v db="$POSTGRES_DB" \
  -f /opt/reader-role.sql
