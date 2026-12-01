#!/usr/bin/env bash
# ==============================================================================
# Pha 08 — Gỡ DWH Postgres CŨ sau khi lakehouse đã đối chiếu khớp (21/21 bảng) và Metabase đã chuyển sang Trino.
#   bash scripts/ops/decommission-legacy-dwh.sh            # CHẠY THỬ: chỉ in việc sẽ làm
#   bash scripts/ops/decommission-legacy-dwh.sh --execute  # THỰC HIỆN (không đảo ngược, cần sao lưu)
# Giữ lại: DB ioc_dwh (chứa DB metabase/airflow/marquez/iceberg_catalog (+ dagster cũ, giữ nguyên dữ liệu) cùng instance), role dwh_reader ở nguồn (Trino dùng).
# Khôi phục nếu cần: pg_restore -U dwh -d ioc_dwh backups/dwh-legacy-20261201/ioc_dwh_raw_silver_gold.dump
# ==============================================================================
set -euo pipefail
cd "$(dirname "$0")/../.."
set -a; . ./.env; set +a
EXEC=0; [ "${1:-}" = "--execute" ] && EXEC=1
BK=backups/dwh-legacy-20261201
PSQL="docker exec -i ioc-dwh-pg psql -U dwh -d ioc_dwh -v ON_ERROR_STOP=1 -At"
run() { if [ $EXEC -eq 1 ]; then echo "  → $1"; eval "$2"; else echo "  [thử] $1"; fi; }

echo "== 0. Kiểm tra bản sao lưu"
(cd $BK && sha256sum -c SHA256SUMS) || { echo "Sao lưu không hợp lệ — dừng"; exit 1; }

echo "== 1. Schema DWH cũ trong ioc_dwh"
SCHEMAS=$($PSQL -c "select string_agg(nspname, ' ') from pg_namespace where nspname in ('raw','silver','gold') or nspname like 'src\_%'")
echo "  sẽ xóa: ${SCHEMAS:-<không còn>} (kèm $($PSQL -c "select pg_size_pretty(sum(pg_total_relation_size(c.oid))) from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname in ('raw','silver','gold')"))"
for s in $SCHEMAS; do run "drop schema $s cascade" "$PSQL -c 'drop schema if exists \"$s\" cascade' >/dev/null"; done
run "drop foreign server ioc_src (postgres_fdw cũ)" "$PSQL -c 'drop server if exists ioc_src cascade' >/dev/null"
run "drop role bi_reader (BI cũ đọc gold)" "$PSQL -c \"do \\$\\$ begin if exists (select 1 from pg_roles where rolname='bi_reader') then execute 'drop owned by bi_reader'; drop role bi_reader; end if; end \\$\\$\" >/dev/null"

echo "== 2. Catalog Trino tạm legacy_dwh"
[ "${SKIP_TRINO:-0}" = "1" ] && echo "  (bỏ qua theo SKIP_TRINO=1 — chạy lại sau)" || run "xóa infra/trino/etc/catalog/legacy_dwh.properties + quyền trong rules.json + khởi động lại Trino" \
    "rm -f infra/trino/etc/catalog/legacy_dwh.properties && python3 -c \"import json;p='infra/trino/etc/rules.json';r=json.load(open(p));r['catalogs'][1]['catalog']=r['catalogs'][1]['catalog'].replace('legacy_dwh|','');r['tables']=[t for t in r['tables'] if t.get('catalog')!='legacy_dwh'];json.dump(r,open(p,'w'),indent=2,ensure_ascii=False)\" && docker restart ioc-trino >/dev/null"

echo "== 3. Kết nối Metabase cũ 'IOC DWH (gold)'"
run "xóa database Metabase trỏ tới Postgres gold" "python3 - <<'PY'
import os, json, urllib.request
U='http://localhost:3000'
def call(m,p,b=None,s=None):
    r=urllib.request.Request(U+p,method=m,data=json.dumps(b).encode() if b is not None else None); r.add_header('Content-Type','application/json')
    if s: r.add_header('X-Metabase-Session',s)
    raw=urllib.request.urlopen(r,timeout=60).read(); return json.loads(raw) if raw else {}
s=call('POST','/api/session',{'username':'admin@ioc-dwh.example.com','password':os.environ['MB_ADMIN_PASSWORD']})['id']
for d in call('GET','/api/database',s=s)['data']:
    if d['name']=='IOC DWH (gold)': call('DELETE',f\"/api/database/{d['id']}\",s=s); print('    đã xóa', d['name'])
PY"

echo "== 4. Việc tay sau khi chạy (mã nguồn, không tự xóa vì chưa commit git)"
echo "  - Bỏ service 'dbt' (dự án cũ legacy/dbt_postgres) khỏi docker-compose.yml; giữ thư mục legacy/dbt_postgres làm tham chiếu hoặc commit rồi xóa."
echo "  - Biến DWH_BI_PASSWORD trong .env không còn dùng."
[ $EXEC -eq 1 ] && echo "XONG." || echo "Đây là CHẠY THỬ. Thêm --execute để thực hiện."
