#!/usr/bin/env bash
# Kiểm thử CDC đầu-cuối (pha 09): sandbox PG -> gateway -> Debezium -> Redpanda -> Iceberg sink -> dbt merge -> recon.
#
#   scripts/tests/test-cdc.sh setup            dựng dịch vụ, seed sandbox, đăng ký connector, chờ snapshot
#   scripts/tests/test-cdc.sh recon            dbt merge trạng thái hiện tại + đối chiếu 4 bảng (Trino)
#   scripts/tests/test-cdc.sh scenario <tên>   1 kịch bản của cdc-change-generator.py rồi đồng bộ + recon
#   scripts/tests/test-cdc.sh latency [lần]    đo độ trễ đầu-cuối (commit nguồn -> thấy trong Iceberg / bảng hiện tại)
#   scripts/tests/test-cdc.sh restart-connect  ghi thay đổi khi Kafka Connect bị dừng/kill -> bật lại -> recon
#   scripts/tests/test-cdc.sh restart-redpanda ghi thay đổi rồi khởi động lại Redpanda giữa chừng -> recon
#   scripts/tests/test-cdc.sh all              chạy tất cả (kèm lấy mẫu RAM docker stats)
#   scripts/tests/test-cdc.sh teardown         xóa connector + slot (giữ dữ liệu)
set -euo pipefail
cd "$(dirname "$0")/../.."
set -a; . ./.env; set +a

CONNECT=http://localhost:${CONNECT_PORT:-8083}
SRC_CONN=cdc-sandbox-source
SINK_CONN=iceberg-sink-raw-cdc
SINK_GROUP=connect-$SINK_CONN
TABLES=(report_form report_sheet report_row report_cell)
GEN="python3 scripts/tools/cdc-change-generator.py"
STATS_FILE=${CDC_STATS_FILE:-/tmp/cdc-docker-stats.tsv}

log() { echo "[$(date +%T)] $*" >&2; }
trino() { docker exec -e TRINO_PASSWORD="$TRINO_ADMIN_PASSWORD" ioc-trino trino --server https://localhost:8443 --insecure \
            --user admin --password --output-format TSV --execute "$1" 2>/dev/null; }
dbt() { docker exec -w /opt/dbt -e DBT_PROFILES_DIR=/opt/dbt ioc-airflow /opt/venv/bin/dbt "$@"; }
now_ms() { date +%s%3N; }

put_connector() {  # $1 tên, $2 file JSON (chỉ phần config)
  curl -fsS -X PUT -H 'Content-Type: application/json' --data @"$2" "$CONNECT/connectors/$1/config" >/dev/null
  log "connector $1 đã đăng ký"
}

wait_connect() { until curl -fs "$CONNECT/connectors" >/dev/null 2>&1; do sleep 2; done; }

connector_state() {
  curl -fs "$CONNECT/connectors/$1/status" | python3 -c \
    'import json,sys; s=json.load(sys.stdin); print(s["connector"]["state"], *[t["state"] for t in s["tasks"]])'
}

sink_lag() {  # tổng lag của nhóm consumer sink trên các topic raw.cdc_* (offset chỉ commit SAU khi commit Iceberg)
  docker exec ioc-redpanda rpk group describe "$SINK_GROUP" 2>/dev/null \
    | awk '$1 ~ /^raw\.cdc_/ { if ($6 == "-" || $6 == "") miss=1; else lag += $6 } END { print (miss ? -1 : lag + 0) }'
}

# Đồng bộ: ghi 1 marker vào nguồn, chờ marker hiện trong changelog Iceberg và lag sink = 0.
# Debezium phát theo thứ tự commit -> khi marker đã ra và lag = 0 thì mọi thay đổi trước đó đã nằm trong Iceberg.
# In ra: <ms commit->thấy marker trong changelog>
sync_changelog() {
  local timeout=${1:-900} m t0 t1 n lag
  m=$($GEN marker | python3 -c 'import json,sys; d=json.load(sys.stdin); print(d["stats"]["marker"], d["committed_at_ms"])')
  local marker=${m% *} t0=${m#* }
  local deadline=$(( $(date +%s) + timeout ))
  until n=$(trino "select count(*) from iceberg.raw.cdc_public__report_form where lock_reason = '$marker'") && [[ "${n:-0}" -ge 1 ]]; do
    (( $(date +%s) > deadline )) && { log "HẾT GIỜ chờ marker $marker"; return 1; }
    sleep 1
  done
  t1=$(now_ms)
  until lag=$(sink_lag) && [[ "$lag" == "0" ]]; do
    (( $(date +%s) > deadline )) && { log "HẾT GIỜ chờ lag sink = 0 (lag=$lag)"; return 1; }
    sleep 2
  done
  echo $(( t1 - t0 ))
}

state_and_recon() {  # dbt merge trạng thái hiện tại + đối chiếu; in dòng RECON và trả mã 1 nếu có FAIL
  local t0 out
  t0=$(date +%s)
  dbt run -s tag:cdc --vars '{cdc_enabled: true}' >/tmp/cdc-dbt-run.log 2>&1 || { tail -30 /tmp/cdc-dbt-run.log; return 1; }
  log "dbt merge xong sau $(( $(date +%s) - t0 ))s"
  out=$(dbt run-operation cdc_recon_all 2>&1 | grep 'RECON' | sed 's/.*RECON /RECON /')
  echo "$out"
  dup=$(trino "select (select count(*) - count(distinct id) from iceberg.raw.cdc_state_public__report_cell)
                    + (select count(*) - count(distinct id) from iceberg.raw.cdc_state_public__report_row)")
  echo "TRUNG_KHOA_TRANG_THAI=$dup"
  # Giá trị TOAST không có trong WAL (thiếu REPLICA IDENTITY FULL) -> Debezium ghi chuỗi giữ chỗ
  toast=$(trino "select count_if(formulas_json = '__debezium_unavailable_value' or cau_hinh_json = '__debezium_unavailable_value'
                   or carry_json = '__debezium_unavailable_value') from iceberg.raw.cdc_state_public__report_form")
  echo "TOAST_GIU_CHO=$toast"
  [[ $(grep -c "'OK'" <<<"$out") == "${#TABLES[@]}" && "$dup" == "0" && "$toast" == "0" ]]
}

changelog_dups() {  # sự kiện lặp trong changelog (cùng id + LSN + op) — chấp nhận được (at-least-once), dbt gộp
  for t in "${TABLES[@]}"; do
    echo -n "$t: "
    trino "select count(*) - count(distinct (cast(id as varchar), _lsn, _op)) from iceberg.raw.cdc_public__$t"
  done | tr '\n' ' '; echo
}

result() { echo "KET_QUA|$1|$2|$3"; }   # kịch bản | ĐẠT/KHÔNG ĐẠT | ghi chú

cmd_setup() {
  docker compose --profile lakehouse --profile cdc up -d --no-deps cdc-sandbox redpanda >/dev/null
  until [[ "$(docker inspect -f '{{.State.Health.Status}}' ioc-redpanda)" == healthy ]]; do sleep 2; done
  scripts/tools/cdc-sandbox-seed-from-source.sh
  docker exec ioc-redpanda rpk topic create control-iceberg -p 1 -r 1 >/dev/null 2>&1 || true
  docker compose --profile lakehouse --profile cdc up -d --no-deps kafka-connect >/dev/null
  wait_connect
  put_connector "$SINK_CONN" infra/cdc/connectors/iceberg-sink-raw-cdc.json
  put_connector "$SRC_CONN" infra/cdc/connectors/debezium-source-cdc-sandbox.json
  local t0; t0=$(date +%s)
  log "chờ snapshot ban đầu vào Iceberg..."
  sync_changelog 3600 >/dev/null
  log "snapshot vào changelog sau $(( $(date +%s) - t0 ))s"
  for t in "${TABLES[@]}"; do echo "changelog $t: $(trino "select count(*) from iceberg.raw.cdc_public__$t")"; done
}

cmd_recon() { state_and_recon; }

cmd_scenario() {
  local name=$1; shift
  local out lat
  out=$($GEN "$name" "$@"); log "$out"
  lat=$(sync_changelog) || { result "$name" "KHÔNG ĐẠT" "không đồng bộ được"; return 1; }
  if state_and_recon; then result "$name" "ĐẠT" "$out"; else result "$name" "KHÔNG ĐẠT" "$out"; return 1; fi
}

cmd_latency() {
  local runs=${1:-5} i lat t0 t1
  for ((i = 1; i <= runs; i++)); do
    lat=$(sync_changelog)
    echo "LATENCY_CHANGELOG_MS=$lat"
  done
  t0=$(now_ms); dbt run -s tag:cdc --vars '{cdc_enabled: true}' >/dev/null 2>&1; t1=$(now_ms)
  echo "DBT_MERGE_MS=$(( t1 - t0 ))"
}

cmd_restart_connect() {
  log "dừng Kafka Connect (graceful) rồi ghi thay đổi khi connector không chạy"
  docker stop ioc-kafka-connect >/dev/null
  $GEN insert --seed 0.11 >&2; $GEN update --seed 0.12 >&2
  docker start ioc-kafka-connect >/dev/null; wait_connect
  sync_changelog >/dev/null
  local ok=1; state_and_recon || ok=0
  log "kill -9 Kafka Connect GIỮA giao dịch lớn đang truyền"
  $GEN big-txn --n 50000 --seed 0.13 >&2
  sleep 3; docker kill ioc-kafka-connect >/dev/null
  docker start ioc-kafka-connect >/dev/null; wait_connect
  sync_changelog >/dev/null
  state_and_recon || ok=0
  echo "SU_KIEN_LAP_CHANGELOG: $(changelog_dups)"
  log "trạng thái: $SRC_CONN=$(connector_state $SRC_CONN) $SINK_CONN=$(connector_state $SINK_CONN)"
  (( ok )) && result restart-connect "ĐẠT" "stop + kill -9" || { result restart-connect "KHÔNG ĐẠT" ""; return 1; }
}

cmd_restart_redpanda() {
  log "ghi thay đổi rồi khởi động lại Redpanda ngay lập tức"
  $GEN update --n 20000 --seed 0.21 >&2
  docker restart ioc-redpanda >/dev/null
  until [[ "$(docker inspect -f '{{.State.Health.Status}}' ioc-redpanda)" == healthy ]]; do sleep 2; done
  $GEN delete --seed 0.22 >&2
  sync_changelog 900 >/dev/null
  log "trạng thái: $SRC_CONN=$(connector_state $SRC_CONN) $SINK_CONN=$(connector_state $SINK_CONN)"
  if state_and_recon; then result restart-redpanda "ĐẠT" "$(changelog_dups)"; else result restart-redpanda "KHÔNG ĐẠT" ""; return 1; fi
}

stats_sampler() {  # lấy mẫu RAM mỗi 5s: thời gian, container, MiB
  while true; do
    docker stats --no-stream --format '{{.Name}}\t{{.MemUsage}}' | awk -v t="$(date +%T)" -F'\t' '{
      split($2, a, " / "); v = a[1]; m = v + 0
      if (v ~ /GiB/) m *= 1024; else if (v ~ /KiB/) m /= 1024
      printf "%s\t%s\t%.0f\n", t, $1, m }' >>"$STATS_FILE"
    sleep 5
  done
}

stats_peak() {
  awk -F'\t' '{ if ($3 > p[$2]) p[$2] = $3; s[$1] += $3 } END {
    for (c in p) printf "RAM_PEAK_MIB %-28s %d\n", c, p[c]; for (t in s) if (s[t] > tot) tot = s[t]
    printf "RAM_PEAK_TONG_MIB %d\n", tot }' "$STATS_FILE" | sort
}

cmd_all() {
  : >"$STATS_FILE"; stats_sampler & local sp=$!; trap "kill $sp 2>/dev/null" EXIT
  local rc=0
  cmd_setup
  if state_and_recon; then result snapshot "ĐẠT" "snapshot ban đầu"; else result snapshot "KHÔNG ĐẠT" ""; rc=1; fi
  for s in insert update delete add-column big-txn; do cmd_scenario "$s" || rc=1; done
  cmd_latency 5 || rc=1
  cmd_restart_connect || rc=1
  cmd_restart_redpanda || rc=1
  kill $sp 2>/dev/null; stats_peak
  return $rc
}

cmd_teardown() {
  curl -fsS -X DELETE "$CONNECT/connectors/$SRC_CONN" || true
  curl -fsS -X DELETE "$CONNECT/connectors/$SINK_CONN" || true
  docker exec ioc-cdc-sandbox psql -U postgres -d ioc_cdc_sandbox -c \
    "select pg_drop_replication_slot(slot_name) from pg_replication_slots where slot_name = 'dbz_lakehouse_cdc'" || true
}

case "${1:-}" in
  setup) cmd_setup ;;
  recon) cmd_recon ;;
  scenario) shift; cmd_scenario "$@" ;;
  latency) shift; cmd_latency "$@" ;;
  restart-connect) cmd_restart_connect ;;
  restart-redpanda) cmd_restart_redpanda ;;
  all) cmd_all ;;
  teardown) cmd_teardown ;;
  *) sed -n '2,12p' "$0"; exit 2 ;;
esac
