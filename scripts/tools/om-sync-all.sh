#!/usr/bin/env bash
# Đồng bộ toàn bộ OpenMetadata theo đúng thứ tự: bash scripts/tools/om-sync-all.sh [--no-profiler]
# Có khóa chống chạy chồng; bỏ qua nếu pipeline raw/core/mart/demo đang chạy. Một bước lỗi không chặn bước sau;
# thoát mã 1 nếu có bước lỗi. Không trigger DAG, không ghi vào nguồn.
# Mô tả pipeline (+ mô tả task) do om-sync-airflow.py (ioc-airflow) và om-sync-gateway.py (ioc-collector) ghi, sau ingest dbt (cần manifest).
set -uo pipefail
cd "$(dirname "$0")/../.."
export PYTHONDONTWRITEBYTECODE=1
exec 9>/tmp/ioc-om-sync.lock
flock -n 9 || { echo "om-sync-all đang chạy ở tiến trình khác, bỏ qua."; exit 0; }
set -a; . ./.env; set +a

STEPS=("om-ingest.sh trino" "om-ingest.sh dbt" "om-assign-dq-dimensions.py" "om-gen-postgres-filter.py --apply" "om-ingest.sh postgres" "om-ingest.sh redpanda" "om-ingest.sh s3"
       "om-sync-airflow.py" "om-sync-gateway.py" "om-sync-cdc.py" "om-sync-analytics.py" "om-add-lineage.py" "om-ingest.sh superset" "om-assign-domains.py"
       "om-build-data-products.py" "om-enrich-catalog.py" "om-fill-descriptions.py" "om-tag-table-dag.py" "om-tidy-services.py" "om-build-metrics.py" "om-refresh-lineage-edges.py" "om-link-task-nodes.py"
       "om-column-lineage.py" "om-crawl-lineage.py" "om-kpi-summary.py")
[ "${1:-}" = --no-profiler ] || STEPS+=("om-ingest.sh profiler" "om-push-sample-data.py")
STEPS+=("om-setup-alerts.py" "om-certify-tables.py" "om-export-host-status.py")

FAILED=()
for step in "${STEPS[@]}"; do
  # Kiểm trước TỪNG bước: pipeline có thể bắt đầu giữa chừng. Không hỏi được Airflow thì cũng dừng cho an toàn.
  python3 scripts/tools/om-sync-airflow.py --check-busy; rc=$?
  [ $rc -eq 3 ] && { echo "$(date '+%F %T') Bỏ qua từ bước '$step'."; break; }
  [ $rc -ne 0 ] && { echo "Không kiểm tra được Airflow (mã $rc), dừng."; exit 1; }
  read -r script arg <<<"$step"
  echo "== $(date '+%F %T') $step"
  runner=python3; [[ $script == *.sh ]] && runner=bash
  # 9>&- : tiến trình con không giữ khóa
  $runner "scripts/tools/$script" $arg 9>&- || { echo "LỖI: $step"; FAILED+=("$step"); }
done
if [ ${#FAILED[@]} -gt 0 ]; then printf 'Bước lỗi: %s\n' "${FAILED[@]}"; exit 1; fi
echo "$(date '+%F %T') om-sync-all xong."
