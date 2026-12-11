#!/usr/bin/env bash
# Sao lưu lakehouse ra đĩa host (ngoài volume Docker): bash scripts/ops/backup-lakehouse.sh [số-bản-giữ=7]
# Đổi nơi lưu (vd ổ khác): BACKUP_ROOT=/mnt/d/ioc-backup bash scripts/ops/backup-lakehouse.sh
#  1) pg_dump các DB quan trọng trong ioc-dwh-pg -> backups/lakehouse/<ngày-giờ>/*.dump (GIỮ n bản gần nhất)
#  2) chép TĂNG DẦN các bucket S3 (lakehouse, backup) -> backups/lakehouse/s3/ (file Iceberg bất biến: chỉ chép file mới, không xóa bản cũ)
# THỨ TỰ QUAN TRỌNG: dump catalog TRƯỚC, chép S3 SAU, để mọi file mà catalog nhắc tới đều có trong bản S3.
# Đừng chạy trùng giờ bảo trì Iceberg (03:30). Khôi phục: xem docs/architecture/ha-tang-hien-tai.md mục 8.
set -euo pipefail
cd "$(dirname "$0")/../.."
KEEP="${1:-7}"
set -a; . ./.env; set +a
ROOT="${BACKUP_ROOT:-backups/lakehouse}"; STAMP=$(date +%Y%m%d-%H%M); OUT="$ROOT/$STAMP"
mkdir -p "$OUT" "$ROOT/s3"

for db in iceberg_catalog airflow superset openmetadata; do
  docker exec ioc-dwh-pg pg_dump -U dwh -Fc "$db" > "$OUT/$db.dump"
  echo "pg_dump $db: $(du -h "$OUT/$db.dump" | cut -f1)"
done

# 1b) Khôi phục dump vào Postgres sao lưu RIÊNG (ioc-backup-db) và đối chiếu số dòng với bản gốc.
#     Chưa bật container thì bỏ qua (chỉ còn file dump). Dùng làm bản sao nóng: trỏ catalog sang đó khi mất ioc-dwh-pg.
if docker ps --format '{{.Names}}' | grep -q '^ioc-backup-db$'; then
  for db in iceberg_catalog airflow superset openmetadata; do
    docker exec ioc-backup-db psql -U backup -d postgres -qc "DROP DATABASE IF EXISTS $db WITH (FORCE)"
    docker exec ioc-backup-db psql -U backup -d postgres -qc "CREATE DATABASE $db"
    docker exec -i ioc-backup-db pg_restore -U backup -d "$db" --no-owner --no-privileges < "$OUT/$db.dump" 2>/dev/null || true
    cnt='select sum((xpath($$/row/c/text()$$, query_to_xml(format($$select count(*) as c from %I.%I$$, schemaname, tablename), false, true, $$$$)))[1]::text::int) from pg_tables where schemaname=$$public$$'
    a=$(docker exec ioc-dwh-pg psql -U dwh -d "$db" -Atc "$cnt"); b=$(docker exec ioc-backup-db psql -U backup -d "$db" -Atc "$cnt")
    echo "bản sao $db: nguồn=$a, sao lưu=$b $([ "$a" = "$b" ] && echo KHỚP || echo 'LỆCH (đang ghi giữa lúc dump?)')"
  done
else
  echo "(ioc-backup-db chưa chạy: chỉ lưu file dump. Bật: docker compose --profile backup up -d backup-db)"
fi

S3_ENDPOINT="http://127.0.0.1:${S3_PORT:-8333}" S3_DEST="$ROOT/s3" python3 - <<'PY'
import os, boto3
from botocore.exceptions import ClientError
s3 = boto3.client("s3", endpoint_url=os.environ["S3_ENDPOINT"], aws_access_key_id=os.environ["S3_ACCESS_KEY"],
                  aws_secret_access_key=os.environ["S3_SECRET_KEY"], region_name="us-east-1")
dest, new, kept = os.environ["S3_DEST"], 0, 0
missing = []
for bucket in ("lakehouse", "backup"):
    for page in s3.get_paginator("list_objects_v2").paginate(Bucket=bucket):
        for o in page.get("Contents", []):
            path = os.path.join(dest, bucket, o["Key"])
            if os.path.exists(path) and os.path.getsize(path) == o["Size"]:
                kept += 1; continue
            os.makedirs(os.path.dirname(path), exist_ok=True)
            try:
                s3.download_file(bucket, o["Key"], path); new += 1
            except ClientError as e:  # object bị xóa/không đọc được giữa lúc liệt kê và tải
                missing.append(f'{bucket}/{o["Key"]} ({e.response["Error"]["Code"]})')
print(f"s3: chép mới {new}, đã có {kept}, không đọc được {len(missing)}")
for m in missing[:10]: print("  !", m)
PY

# Giữ KEEP bản dump gần nhất (thư mục có tên ngày-giờ), không đụng s3/
ls -1d "$ROOT"/20* 2>/dev/null | sort | head -n -"$KEEP" | xargs -r rm -rf
echo "XONG: $OUT ($(du -sh "$ROOT" | cut -f1) tổng)"
