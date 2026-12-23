#!/usr/bin/env bash
# Chạy ingestion OpenMetadata một lần: bash scripts/tools/om-ingest.sh <trino|dbt|postgres|redpanda|superset|s3|profiler>
# Dùng container python:3.11-slim tạm + venv lưu ở volume ioc_om_ingest_venv (cài 1 lần). Không in mật khẩu/token.
set -euo pipefail
cd "$(dirname "$0")/../.."
KIND="${1:?dùng: om-ingest.sh trino|dbt|postgres|redpanda|superset|profiler}"
set -a; . ./.env; set +a
CFG="infra/openmetadata/ingest-$KIND.yaml"; [ -f "$CFG" ] || { echo "Không có $CFG"; exit 1; }

# Token bot ingestion (dài hạn) lấy bằng tài khoản admin; đổi mật khẩu admin thì đặt OM_ADMIN_PASSWORD trong .env.
PW=$(printf '%s' "${OM_ADMIN_PASSWORD:-admin}" | base64)
ADMIN=$(curl -fsS -X POST http://127.0.0.1:8585/api/v1/users/login -H 'Content-Type: application/json' \
  -d "{\"email\":\"admin@open-metadata.org\",\"password\":\"$PW\"}" | python3 -c 'import sys,json;print(json.load(sys.stdin)["accessToken"])')
BOT=$(curl -fsS -H "Authorization: Bearer $ADMIN" http://127.0.0.1:8585/api/v1/bots/name/ingestion-bot | python3 -c 'import sys,json;print(json.load(sys.stdin)["botUser"]["id"])')
OM_TOKEN=$(curl -fsS -H "Authorization: Bearer $ADMIN" "http://127.0.0.1:8585/api/v1/users/auth-mechanism/$BOT" | python3 -c 'import sys,json;print(json.load(sys.stdin)["config"]["JWTToken"])')
export OM_TOKEN

if [ "$KIND" = dbt ]; then
  d() { flock /tmp/ioc-demo-dbt.lock docker exec -w /opt/dbt -e DBT_PROFILES_DIR=/opt/dbt ioc-airflow /opt/venv/bin/dbt "$@"; }
  d docs generate >/dev/null
  # docs generate ghi đè run_results.json (không có test) -> chạy test sau cùng để OpenMetadata nhận kết quả. Test đỏ vẫn ingest.
  d test >/dev/null || echo "CÓ TEST KHÔNG ĐẠT (xem trong OpenMetadata)"
fi

if [ "$KIND" = s3 ]; then
  if [ -n "${WSL_DISTRO_NAME:-}" ]; then
    # WSL + Docker Desktop: cổng 8333 của host đóng kết nối -> chạy bản kê ngay trong mạng Docker (boto3 có trong venv ingestion)
    _hp="$(wslpath -m "$PWD")"
    _net="$(docker inspect ioc-trino --format '{{range $k,$v := .NetworkSettings.Networks}}{{$k}}{{end}}')"
    export WSLENV="${WSLENV:+$WSLENV:}S3_ACCESS_KEY:S3_SECRET_KEY"
    docker run --rm --network "$_net" -e S3_ENDPOINT=http://seaweedfs:8333 -e S3_ACCESS_KEY -e S3_SECRET_KEY \
      -v ioc_om_ingest_venv:/venv -v "$_hp:/w" -w /w python:3.11-slim /venv/bin/python scripts/tools/om-s3-manifest.py
  else
    python3 scripts/tools/om-s3-manifest.py
  fi
fi
CMD=ingest; [ "$KIND" = profiler ] && CMD=profile
# Tên mạng phụ thuộc tên thư mục dự án (uat_cmc_default trên máy chủ, cmc_uat_default khi clone vào CMC_UAT): lấy từ container thật.
# Chạy trong WSL với docker.exe của Docker Desktop: -v phải là đường dẫn Windows (C:/...), không phải /mnt/c/...
HP="$PWD"
if command -v wslpath >/dev/null 2>&1 && [[ "$PWD" == /mnt/* ]]; then
  HP="$(wslpath -m "$PWD")"
  # docker.exe chỉ thấy biến môi trường của WSL nếu khai trong WSLENV (chuyển giá trị, không in ra)
  export WSLENV="${WSLENV:+$WSLENV:}OM_TOKEN:TRINO_ADMIN_PASSWORD:DWH_SRC_READER_PASSWORD:SUPERSET_ADMIN_PASSWORD:S3_ACCESS_KEY:S3_SECRET_KEY"
fi
NET="${DOCKER_NET:-$(docker inspect ioc-trino --format '{{range $k,$v := .NetworkSettings.Networks}}{{$k}}{{end}}')}"
docker run --rm --memory 900m --network "$NET" -e OM_TOKEN -e TRINO_ADMIN_PASSWORD -e DWH_SRC_READER_PASSWORD -e SUPERSET_ADMIN_PASSWORD -e S3_ACCESS_KEY -e S3_SECRET_KEY \
  -v ioc_om_ingest_venv:/venv -v "$HP/infra/openmetadata:/cfg:ro" \
  -v "$HP/infra/trino/secrets/trino-cert.pem:/certs/trino-cert.pem:ro" -v "$HP/src/dbt_lakehouse:/dbt:ro" \
  python:3.11-slim bash -c '
    [ -x /venv/bin/pip ] || python -m venv /venv
    /venv/bin/pip install -q "openmetadata-ingestion[trino,dbt,postgres,redpanda,superset,s3]==2.1.1.0"
    /venv/bin/python -c "import os,string,sys;print(string.Template(open(sys.argv[1]).read()).substitute(os.environ))" /cfg/ingest-'"$KIND"'.yaml > /tmp/c.yaml
    /venv/bin/metadata '"$CMD"' -c /tmp/c.yaml'
