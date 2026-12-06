#!/usr/bin/env bash
# Dry run khi sửa code dbt: parse + compile, chạy thử model trên schema dryrun_<schema>, rồi dọn. Không ghi bảng thật.
#   scripts/tools/dbt-dry-run.sh                  model *.sql đã đổi so với HEAD (kể cả file mới)
#   scripts/tools/dbt-dry-run.sh <selector> ...   model chỉ định (cú pháp --select của dbt)
# Model không được chọn lấy từ bảng thật (--defer, chỉ đọc). Đổi macro không tự nhận ra: hãy chỉ định model.
set -uo pipefail
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
WORK=${DBT_DRYRUN_PATH:-/tmp/dbt-dryrun}   # thư mục làm việc TRONG container airflow

dbtx() {  # flock: không chạy hai dbt cùng lúc (RAM thấp)
  flock /tmp/ioc-demo-dbt.lock docker exec -w /opt/dbt -e DBT_PROFILES_DIR=/opt/dbt ioc-airflow /opt/venv/bin/dbt "$@"
}
die() { echo "DRY RUN KHÔNG ĐẠT: $*" >&2; exit 1; }

SEL=("$@")
if [ ${#SEL[@]} -eq 0 ]; then
  while read -r f; do
    [ -f "$ROOT/$f" ] && SEL+=("$(basename "$f" .sql)")
  done < <(cd "$ROOT" && { git diff --name-only HEAD -- src/dbt_lakehouse/models
                           git ls-files --others --exclude-standard -- src/dbt_lakehouse/models; } | grep '\.sql$' | sort -u)
fi

echo "== 1. parse";   dbtx parse --target-path "$WORK/state" || die "parse"
echo "== 2. compile"; dbtx compile --quiet --target-path "$WORK/state" || die "compile"
if [ ${#SEL[@]} -eq 0 ]; then echo "Không có model nào đổi: dừng sau compile. DRY RUN ĐẠT"; exit 0; fi

COMMON=(--vars '{dryrun: true}' --defer --state "$WORK/state" --target-path "$WORK/run")
cleanup() {
  echo "== dọn schema dryrun_"
  dbtx run-operation drop_dryrun_schemas --vars '{dryrun: true}' --target-path "$WORK/run" \
    || echo "CẢNH BÁO: chưa dọn được schema dryrun_" >&2
}
trap cleanup EXIT

echo "== 3. chạy thử trên dryrun_: ${SEL[*]}"
dbtx run --select "${SEL[@]}" "${COMMON[@]}" || die "run"
INC=(); for s in "${SEL[@]}"; do INC+=("$s,config.materialized:incremental"); done
echo "== 4. chạy lần hai cho model incremental (kiểm tra nhánh tăng dần)"
dbtx run --select "${INC[@]}" "${COMMON[@]}" || die "run incremental"
echo "== 5. test của các model đã chọn (trên bản dryrun_)"
dbtx test --select "${SEL[@]}" "${COMMON[@]}" || die "test"
echo "DRY RUN ĐẠT"
