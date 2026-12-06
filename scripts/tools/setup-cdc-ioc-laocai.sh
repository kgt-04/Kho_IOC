#!/usr/bin/env bash
# CDC đọc THẲNG DB bản dựng tại máy ioc_laocai (ADR-004 mục A+). Idempotent.
#   setup-cdc-ioc-laocai.sh          bật: role + quyền + REPLICA IDENTITY FULL + publication + 2 connector
#   setup-cdc-ioc-laocai.sh off      tắt: xóa 2 connector + replication slot (giữ role, publication, bảng Iceberg)
# Yêu cầu: DB đã có wal_level=logical (đổi cần restart Postgres), redpanda + kafka-connect đang chạy.
# Mật khẩu lấy từ .env (thiếu thì sinh ngẫu nhiên và ghi thêm), không in ra màn hình.
set -euo pipefail
cd "$(dirname "$0")/../.."

PG=ioc-laocai-pg18
DB=ioc_laocai
SLOT=dbz_ioc_cdc            # trùng tên publication
SRC_CONN=cdc-ioc-source
SINK_CONN=iceberg-sink-raw-cdc-ioc
CONTROL_TOPIC=control-iceberg-cdc-ioc

ensure_secret() {  # ensure_secret <TÊN_BIẾN>
  grep -q "^$1=." .env && return 0
  printf '\n%s=%s\n' "$1" "$(openssl rand -hex 24)" >>.env
  echo "[cdc] đã sinh $1 vào .env"
}
# Kafka Connect chỉ thấy biến CDC_REPL_PASSWORD (đặt lúc tạo container) nên role ioc_cdc_repl dùng chung biến này.
ensure_secret CDC_REPL_PASSWORD
ensure_secret IOC_CDC_DEMO_PASSWORD
set -a; . ./.env; set +a
CONNECT=http://localhost:${CONNECT_PORT:-8083}

pg() { docker exec -i "$PG" psql -U "${POSTGRES_USER:-postgres}" -d "$DB" -v ON_ERROR_STOP=1 -q "$@"; }
http_code() { curl -s -o /dev/null -w '%{http_code}' -m 30 "$@"; }

delete_connector() {
  local c; c=$(http_code -X DELETE "$CONNECT/connectors/$1")
  case $c in 204) echo "[cdc] đã xóa connector $1" ;; 404) ;; *) echo "[cdc] xóa $1 lỗi HTTP $c" >&2; return 1 ;; esac
}
put_connector() {  # put_connector <tên> <file json config>
  curl -fsS -m 60 -o /dev/null -X PUT -H 'Content-Type: application/json' --data @"$2" "$CONNECT/connectors/$1/config"
  echo "[cdc] connector $1 đã đăng ký"
}

if [[ "${1:-on}" == off ]]; then
  delete_connector "$SRC_CONN"; delete_connector "$SINK_CONN"
  end=$(($(date +%s) + 60))
  until [[ "$(pg -Atc "select count(*) from pg_replication_slots where slot_name='$SLOT' and active")" == 0 ]]; do
    (($(date +%s) > end)) && { echo "[cdc] slot vẫn active sau 60s" >&2; exit 1; }
    sleep 2
  done
  pg -Atc "select pg_drop_replication_slot(slot_name) from pg_replication_slots where slot_name='$SLOT'" >/dev/null
  echo "[cdc] đã tắt: không còn slot $SLOT (Postgres không giữ thêm WAL)"
  exit 0
fi

[[ "$(pg -Atc 'show wal_level')" == logical ]] || { echo "[cdc] $DB chưa có wal_level=logical (cần đặt và restart Postgres)" >&2; exit 1; }

# Mật khẩu đi qua stdin (\set), không nằm trên dòng lệnh; tắt log câu lệnh cho phiên này.
{
  printf "\\set repl_pw '%s'\n\\set demo_pw '%s'\n" "$CDC_REPL_PASSWORD" "$IOC_CDC_DEMO_PASSWORD"
  cat <<'SQL'
set log_statement = 'none';
set log_min_error_statement = 'panic';
select not exists (select 1 from pg_roles where rolname = 'ioc_cdc_repl') as need \gset
\if :need
  create role ioc_cdc_repl login replication;
\endif
alter role ioc_cdc_repl with login replication password :'repl_pw';
-- role ghi CHỈ dùng cho demo CDC (dòng demo mang tiền tố code demo_cdc_)
select not exists (select 1 from pg_roles where rolname = 'ioc_cdc_demo') as need \gset
\if :need
  create role ioc_cdc_demo login;
\endif
alter role ioc_cdc_demo with login password :'demo_pw' connection limit 5;
grant connect on database ioc_laocai to ioc_cdc_repl, ioc_cdc_demo;
grant usage on schema public to ioc_cdc_repl, ioc_cdc_demo;
grant select on public.report_form, public.report_sheet, public.report_row, public.report_cell to ioc_cdc_repl;
grant select, insert, update, delete on public.report_form, public.report_sheet, public.report_row, public.report_cell to ioc_cdc_demo;
-- REPLICA IDENTITY FULL: UPDATE không đổi cột TOAST thì pgoutput không gửi giá trị -> Debezium ghi chuỗi giữ chỗ.
select format('alter table public.%I replica identity full', relname) from pg_class
 where relnamespace = 'public'::regnamespace and relname in ('report_form','report_sheet','report_row','report_cell')
   and relreplident <> 'f' \gexec
select not exists (select 1 from pg_publication where pubname = 'dbz_ioc_cdc') as need \gset
\if :need
  create publication dbz_ioc_cdc for table public.report_form, public.report_sheet, public.report_row, public.report_cell;
\endif
SQL
} | pg
echo "[cdc] role, quyền, REPLICA IDENTITY, publication: xong"

docker exec ioc-redpanda rpk topic list | grep -qw "$CONTROL_TOPIC" || docker exec ioc-redpanda rpk topic create "$CONTROL_TOPIC" -p 1 -r 1
put_connector "$SINK_CONN" infra/cdc/connectors/iceberg-sink-raw-cdc-ioc.json
put_connector "$SRC_CONN" infra/cdc/connectors/debezium-source-cdc-ioc.json
echo "[cdc] đã bật. Snapshot ban đầu (nếu slot mới) chạy nền: docker logs -f ioc-kafka-connect"
