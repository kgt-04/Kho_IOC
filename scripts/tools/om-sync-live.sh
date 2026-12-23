#!/usr/bin/env bash
# Đồng bộ NHẸ trạng thái chạy vào OpenMetadata (vài chục giây), để xem gần thời gian thực thay vì chờ om-sync-all (vài phút, nặng):
#   - trạng thái các run DAG Airflow, gateway, CDC            (om-sync-airflow.py, om-sync-gateway.py, om-sync-cdc.py)
# KHÔNG gồm kết quả dbt test: om-ingest.sh dbt tự chạy dbt docs generate + dbt test (~100 giây, tải Trino, đè manifest) nên chỉ chạy trong om-sync-all.
# Không chạm Trino nặng, không profiler, không dựng lại lineage. Có khóa riêng, bỏ qua nếu om-sync-all đang chạy.
# Chạy tay: bash scripts/tools/om-sync-live.sh      Đặt lịch (Windows, 10 phút/lần): scripts/setup/om-live-task.ps1
set -uo pipefail
cd "$(dirname "$0")/../.."
export PYTHONDONTWRITEBYTECODE=1
exec 9>/tmp/ioc-om-sync-live.lock
flock -n 9 || { echo "om-sync-live đang chạy, bỏ qua."; exit 0; }
exec 8>/tmp/ioc-om-sync.lock
flock -n 8 || { echo "om-sync-all đang chạy, bỏ qua lần này."; exit 0; }
set -a; . ./.env; set +a
rc=0
steps=("python3 scripts/tools/om-sync-airflow.py" "python3 scripts/tools/om-sync-gateway.py" "python3 scripts/tools/om-sync-cdc.py")
for step in "${steps[@]}"; do
  echo "== $(date '+%F %T') $step"
  $step 2>&1 | tail -3 || rc=1
done
exit $rc
