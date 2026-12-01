#!/usr/bin/env bash
# Seed sandbox CDC (pha 09): sao chép 4 bảng public.report_* từ nguồn ioc_laocai sang ioc-cdc-sandbox,
# tạo role replication (Debezium), role chỉ đọc (Trino src_cdc_sandbox) và publication.
#  - Nguồn CHỈ ĐỌC: pg_dump (schema + data) qua docker exec, không đổi cấu hình/không ghi nguồn.
#  - Idempotent: nếu sandbox đã có bảng thì bỏ qua bước sao chép (dùng --force để làm lại từ đầu).
# Dùng: scripts/tools/cdc-sandbox-seed-from-source.sh [--force]
set -euo pipefail
cd "$(dirname "$0")/../.."
set -a; . ./.env; set +a

SRC=ioc-laocai-pg18
SBX=ioc-cdc-sandbox
DB=ioc_cdc_sandbox
TABLES=(report_form report_sheet report_row report_cell)
: "${CDC_REPL_PASSWORD:?Thiếu CDC_REPL_PASSWORD trong .env}"
: "${CDC_READER_PASSWORD:?Thiếu CDC_READER_PASSWORD trong .env}"

sbx_psql() { docker exec -i "$SBX" psql -U postgres -d "$DB" -v ON_ERROR_STOP=1 -q "$@"; }

have=$(sbx_psql -Atc "select count(*) from pg_tables where schemaname='public' and tablename like 'report_%'")
if [[ "${1:-}" == "--force" && "$have" != "0" ]]; then
  echo "[seed] --force: xóa publication + bảng cũ trong sandbox"
  sbx_psql -c "drop publication if exists dbz_lakehouse_cdc" \
           -c "drop table if exists public.report_cell, public.report_row, public.report_sheet, public.report_form cascade"
  have=0
fi

if [[ "$have" == "0" ]]; then
  echo "[seed] pg_dump (chỉ đọc) ${TABLES[*]} từ $SRC -> $SBX"
  args=(); for t in "${TABLES[@]}"; do args+=(-t "public.$t"); done
  t0=$(date +%s)
  docker exec "$SRC" pg_dump -U postgres -d ioc_laocai --no-owner --no-privileges "${args[@]}" | sbx_psql >/dev/null
  echo "[seed] xong sao chép sau $(( $(date +%s) - t0 ))s"
else
  echo "[seed] sandbox đã có bảng -> bỏ qua sao chép"
fi

echo "[seed] role + publication"
{
  printf "\\set repl_pw '%s'\n\\set reader_pw '%s'\n" "$CDC_REPL_PASSWORD" "$CDC_READER_PASSWORD"
  cat <<'SQL'
select not exists (select 1 from pg_roles where rolname = 'cdc_repl') as need_repl \gset
\if :need_repl
  create role cdc_repl login replication;
\endif
alter role cdc_repl with login replication password :'repl_pw';
select not exists (select 1 from pg_roles where rolname = 'cdc_reader') as need_reader \gset
\if :need_reader
  create role cdc_reader login;
\endif
alter role cdc_reader with login password :'reader_pw';
grant connect on database ioc_cdc_sandbox to cdc_repl, cdc_reader;
grant usage on schema public to cdc_repl, cdc_reader;
grant select on public.report_form, public.report_sheet, public.report_row, public.report_cell to cdc_repl, cdc_reader;
alter default privileges in schema public grant select on tables to cdc_reader;
-- REPLICA IDENTITY FULL: UPDATE không đổi cột TOAST (text/json lớn) thì pgoutput KHÔNG gửi giá trị -> Debezium ghi
-- '__debezium_unavailable_value'. FULL gửi kèm ảnh cũ để Debezium lấy lại giá trị (đổi lại WAL lớn hơn).
alter table public.report_form replica identity full;
alter table public.report_sheet replica identity full;
alter table public.report_row replica identity full;
alter table public.report_cell replica identity full;
select not exists (select 1 from pg_publication where pubname = 'dbz_lakehouse_cdc') as need_pub \gset
\if :need_pub
  create publication dbz_lakehouse_cdc for table public.report_form, public.report_sheet, public.report_row, public.report_cell;
\endif
SQL
} | sbx_psql

sbx_psql -Atc "select 'report_form='||(select count(*) from report_form)||' report_sheet='||(select count(*) from report_sheet)
               ||' report_row='||(select count(*) from report_row)||' report_cell='||(select count(*) from report_cell)"
