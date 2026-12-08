#!/usr/bin/env bash
# Chiếu cho người xem demo: số tờ khai giả lập ở từng chặng CDC (nguồn -> changelog -> cdc_state -> mart).
#   scripts/tools/xem-cdc.sh          # in 1 lần;   watch -n 10 scripts/tools/xem-cdc.sh   # tự làm mới
cd "$(dirname "$0")/../.." || exit 1
set -a; . ./.env; set +a
tq() { docker exec -e TRINO_PASSWORD="$TRINO_ADMIN_PASSWORD" ioc-trino trino --server https://localhost:8443 --insecure \
  --user admin --password --output-format TSV --execute "$1" 2>/dev/null | tail -1; }
src=$(docker exec ioc-laocai-pg18 psql -U postgres -d ioc_laocai -Atc "select count(*) from report_sheet where source='gia_lap_cdc'")
printf '%s\n' "$(date +%T)   tờ khai giả lập đang có"
printf '  1. DB nguồn (Postgres)         %s\n' "$src"
printf '  2. Changelog (sự kiện CDC)     %s sự kiện\n' "$(tq "select count(*) from iceberg.raw.cdc_ioc_public__report_sheet where source='gia_lap_cdc' and _ts_ms > to_unixtime(current_date)*1000")"
printf '  3. cdc_state (trạng thái)      %s\n' "$(tq "select count(*) from iceberg.raw.cdc_state_ioc_public__report_sheet where source='gia_lap_cdc'")"
printf '  4. Mart (dashboard đọc)        %s   | tổng tờ khai: %s\n' \
  "$(tq "select count(*) from iceberg.mart_tien_do_bieu.trang_thai_bieu where ky = 'D' || cast(current_date as varchar)")" \
  "$(tq "select count(*) from iceberg.mart_tien_do_bieu.trang_thai_bieu")"
