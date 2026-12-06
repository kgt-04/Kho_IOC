#!/usr/bin/env bash
# Thư viện chung cho demo 4 luồng. Được source bởi scripts/demo/demo.sh và flows/*.sh.
# Mỗi file flow khai báo: FLOW_TITLE, STEPS=(ten_ham_1 ...), hàm flow_reset (tùy chọn), flow_check (tùy chọn).
# Mỗi hàm bước: gọi explain trước, chạy lệnh thật, trả mã khác 0 nếu KHÔNG đạt.
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)
cd "$ROOT" || exit 1
set -a; . ./.env; set +a

C_H=$'\033[1;36m'; C_OK=$'\033[1;32m'; C_ERR=$'\033[1;31m'; C_DIM=$'\033[2m'; C_0=$'\033[0m'

# explain "Tiêu đề" "Đầu vào" "Xử lý (công cụ)" "Đầu ra"
explain() {
  printf '\n%s▶ %s%s\n' "$C_H" "$1" "$C_0"
  printf '  Đầu vào : %s\n  Xử lý   : %s\n  Đầu ra  : %s\n' "$2" "$3" "$4"
}
note() { printf '%s  %s%s\n' "$C_DIM" "$*" "$C_0"; }
ok()   { printf '%s  ✔ %s%s\n' "$C_OK" "$*" "$C_0"; }
fail() { printf '%s  ✘ %s%s\n' "$C_ERR" "$*" "$C_0"; return 1; }

# Truy vấn Trino (TSV, không tiêu đề)
tq() {
  docker exec -e TRINO_PASSWORD="$TRINO_ADMIN_PASSWORD" ioc-trino trino --server https://localhost:8443 --insecure \
    --user admin --password --output-format TSV --execute "$1" 2>/dev/null
}
# Bảng có tiêu đề để chiếu cho người xem
tshow() {
  docker exec -e TRINO_PASSWORD="$TRINO_ADMIN_PASSWORD" ioc-trino trino --server https://localhost:8443 --insecure \
    --user admin --password --output-format ALIGNED --execute "$1" 2>/dev/null
}
# dbt trong container airflow; flock để KHÔNG có hai dbt chạy cùng lúc (RAM thấp). Trả mã lỗi của dbt.
dbtx() {
  flock /tmp/ioc-demo-dbt.lock docker exec -w /opt/dbt -e DBT_PROFILES_DIR=/opt/dbt ioc-airflow /opt/venv/bin/dbt "$@" \
    | sed 's/\x1b\[[0-9;]*m//g'
  return "${PIPESTATUS[0]}"
}
loaderx() { docker exec -w /opt/loader ioc-airflow /opt/venv/bin/python load_files.py "$@" 2>&1 | grep -v -i lineage; return "${PIPESTATUS[0]}"; }

need_containers() {  # need_containers ioc-trino ioc-airflow ...
  local miss=0 c
  for c in "$@"; do
    docker ps --format '{{.Names}}' | grep -qx "$c" || { fail "container $c chưa chạy"; miss=1; }
  done
  return $miss
}
