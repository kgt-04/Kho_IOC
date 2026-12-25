#!/usr/bin/env bash
# Dọn vỏ thư mục RỖNG trên s3://lakehouse/warehouse sau khi chuyển schema (di_chuyen_schema.py) hoặc sau lần dựng lỗi.
#   bash scripts/ops/s3-don-thu-muc-rong.sh            # chỉ liệt kê
#   bash scripts/ops/s3-don-thu-muc-rong.sh --apply    # xóa
# Chỉ xóa thư mục thỏa CẢ BA: (1) catalog Iceberg không tham chiếu (cũng không phải tổ tiên của bảng nào), (2) tổng dung lượng 0 byte,
# (3) nằm ở một trong hai chỗ: cấp 1 của warehouse/ (thư mục schema cũ), hoặc cấp bảng trong các tầng mart/ quality/ tmp/.
# Thư mục có dữ liệu mà catalog không nhắc tới chỉ được báo cáo, KHÔNG tự xóa. Chạy được ở WSL; cần docker.
set -euo pipefail
APPLY=0; [ "${1:-}" = "--apply" ] && APPLY=1
W=/buckets/lakehouse/warehouse
weed() { docker exec -i ioc-seaweedfs weed shell 2>/dev/null; }
ls_dir() { printf 'fs.ls %s\n' "$1" | weed | grep -v '^>' | tr -d '/' | grep -v '^$' || true; }
size() { printf 'fs.du %s\n' "$1" | weed | tail -1 | sed -E 's/.*logical size:[ ]*([0-9]+).*/\1/'; }

REF=$(docker exec ioc-dwh-pg psql -U dwh -d iceberg_catalog -Atc "select metadata_location from iceberg_tables" \
      | sed -E 's|s3://lakehouse/warehouse/||; s|/metadata/.*||')
[ -n "$REF" ] || { echo "không đọc được catalog, dừng"; exit 1; }
duoc_dung() { # $1 = đường dẫn tương đối; true nếu bằng/ở trong/là tổ tiên của một bảng đang dùng
  echo "$REF" | awk -v p="$1" '$0==p || index($0, p"/")==1 || index(p, $0"/")==1 {f=1} END{exit !f}'
}
xoa=0; giu=0
xu_ly() {
  local rel="$1"
  duoc_dung "$rel" && return 0
  local sz; sz=$(size "$W/$rel")
  if [ "${sz:-1}" = "0" ]; then
    if [ $APPLY -eq 1 ]; then printf 'fs.rm -r %s\n' "$W/$rel" | weed >/dev/null; echo "đã xóa: $rel"; else echo "sẽ xóa (rỗng): $rel"; fi
    xoa=$((xoa+1))
  else
    echo "!! có dữ liệu (${sz} byte) nhưng catalog không dùng, KHÔNG xóa: $rel"; giu=$((giu+1))
  fi
}
for d in $(ls_dir "$W"); do
  case "$d" in mart|quality|tmp) ;; *) xu_ly "$d" ;; esac
done
for tang in mart quality tmp; do
  for s in $(ls_dir "$W/$tang"); do
    for t in $(ls_dir "$W/$tang/$s"); do xu_ly "$tang/$s/$t"; done
  done
done
echo "tổng: $xoa thư mục rỗng$( [ $APPLY -eq 1 ] && echo ' đã xóa' || echo ' sẽ xóa (chạy lại với --apply)'), $giu thư mục có dữ liệu giữ lại để kiểm tra"
