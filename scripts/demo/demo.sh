#!/usr/bin/env bash
# Demo 4 luồng dữ liệu vào lakehouse.
#   demo.sh check                 kiểm tra điều kiện trước giờ demo
#   demo.sh list                  liệt kê luồng và bước
#   demo.sh <a|b|c|d> <số bước>   chạy TỪNG BƯỚC (giải thích)
#   demo.sh <a|b|c|d> all         chạy cả luồng
#   demo.sh e2e                   chạy cả 4 luồng, in bảng tổng kết
#   demo.sh reset <a|b|c|d>       đưa dữ liệu demo của luồng về ban đầu
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib/common.sh"

flow_file() { ls "$HERE"/flows/"$1"-*.sh 2>/dev/null | head -1; }
load_flow() {
  local f; f=$(flow_file "$1"); [ -n "$f" ] || { echo "Không có luồng '$1' (a|b|c|d)"; exit 2; }
  unset -f flow_reset flow_check; STEPS=(); . "$f"
}
RESULTS=()
run_step() {  # run_step <luồng> <chỉ số từ 1>
  local fn=${STEPS[$(($2-1))]:-} t0 rc
  [ -n "$fn" ] || { echo "Luồng $1 có ${#STEPS[@]} bước"; return 2; }
  t0=$(date +%s); "$fn"; rc=$?
  RESULTS+=("$1|$2|$fn|$([ $rc -eq 0 ] && echo ĐẠT || echo KHÔNG)|$(($(date +%s)-t0))")
  return $rc
}
run_flow() {  # dừng ở bước lỗi đầu tiên (bước sau phụ thuộc bước trước)
  load_flow "$1"; printf '\n%s===== %s =====%s\n' "$C_H" "$FLOW_TITLE" "$C_0"
  local i; for i in $(seq 1 ${#STEPS[@]}); do run_step "$1" "$i" || return 1; done
}
summary() {
  printf '\n%-6s %-5s %-34s %-7s %s\n' LUỒNG BƯỚC TÊN KẾT-QUẢ GIÂY
  local r a b c d e; for r in "${RESULTS[@]}"; do IFS='|' read -r a b c d e <<<"$r"; printf '%-6s %-5s %-34s %-7s %s\n' "$a" "$b" "$c" "$d" "$e"; done
}

case "${1:-help}" in
  check)
    rc=0; need_containers ioc-trino ioc-airflow ioc-dwh-pg ioc-seaweedfs ioc-gateway || rc=1
    for x in a b c d; do [ -n "$(flow_file $x)" ] && { load_flow $x; declare -F flow_check >/dev/null && { flow_check || rc=1; }; }; done
    echo "RAM khả dụng: $(free -m | awk 'NR==2{print $7}') MB (nên >= 1200)"
    [ $rc -eq 0 ] && ok "sẵn sàng demo" || fail "chưa sẵn sàng" ;;
  list)
    for x in a b c d; do [ -n "$(flow_file $x)" ] || continue; load_flow $x; echo; echo "[$x] $FLOW_TITLE"
      i=1; for s in "${STEPS[@]}"; do echo "   $i. $s"; i=$((i+1)); done; done ;;
  a|b|c|d)
    if [ "${2:-}" = all ]; then run_flow "$1"; rc=$?; elif [[ "${2:-}" =~ ^[0-9]+$ ]]; then load_flow "$1"; run_step "$1" "$2"; rc=$?
    else load_flow "$1"; echo "$FLOW_TITLE"; i=1; for s in "${STEPS[@]}"; do echo "  $i. $s"; i=$((i+1)); done; exit 0; fi
    summary; exit $rc ;;
  e2e)
    rc=0; for x in a b c d; do [ -n "$(flow_file $x)" ] && { run_flow $x || rc=1; }; done; summary; exit $rc ;;
  reset)
    load_flow "${2:?a|b|c|d}"; declare -F flow_reset >/dev/null && flow_reset || echo "Luồng này không cần reset" ;;
  *) sed -n 2,8p "$0" ;;
esac
