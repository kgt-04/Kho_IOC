#!/usr/bin/env bash
# Crawl vài CSDL trên analytics.laocai.gov.vn (CHỈ ĐỌC) rồi nạp vào iceberg.raw.ext_analytics__*.
#   scripts/tools/crawl-va-nap.sh <id|tên CSDL> [<id|tên> ...]
# Trước đó dán token vào src/analytics_crawler/.env (CRAWL_TOKEN, hết hạn sau ~8 giờ). Không dán token vào chat/commit.
set -euo pipefail
[ $# -ge 1 ] || { sed -n '2,4p' "$0"; exit 1; }
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
cd "$ROOT/src/analytics_crawler"
for db in "$@"; do python3 main.py --db "$db" --with-rows; done
docker exec -w /opt/loader ioc-airflow /opt/venv/bin/python load_crawl.py
