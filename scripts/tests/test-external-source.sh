#!/usr/bin/env bash
# ==============================================================================
# Kiểm thử luồng nguồn ngoài trên LAKEHOUSE (loader -> iceberg.raw.ext_* (ADR-004: không landing) -> dbt-trino -> mart).
# Yêu cầu: stack `lakehouse` đang chạy, silver/dwh đã chạy ít nhất 1 lần. Chạy từ gốc repo:
#   bash scripts/tests/test-external-source.sh            # đủ kịch bản
#   bash scripts/tests/test-external-source.sh --no-dbt   # chỉ kịch bản loader (S2–S4, S7, S8)
# Cuối cùng khôi phục dữ liệu sạch, an toàn để chạy lặp lại.
# ==============================================================================
set -u   # không dùng pipefail: `grep -q` thoát sớm sẽ làm đường ống báo lỗi giả
set -a; . ./.env; set +a

WITH_DBT=1; [ "${1:-}" = "--no-dbt" ] && WITH_DBT=0
DC="docker compose --profile tools --profile lakehouse"
LOADER="docker exec -w /opt/loader ioc-airflow /opt/venv/bin/python load_files.py"
DBT="docker exec -w /opt/dbt -e DBT_PROFILES_DIR=/opt/dbt ioc-airflow /opt/venv/bin/dbt"
SAMPLE=/data/samples/demo
TESTDIR=data/inbox/_test_demo
ADAPTER=src/dbt_lakehouse/models/silver/external/ext_demo__report_form.sql
PASS=0; FAIL=0
strip() { sed 's/\x1b\[[0-9;]*m//g'; }
T() { docker exec -e TRINO_PASSWORD="$TRINO_ADMIN_PASSWORD" ioc-trino trino --server https://localhost:8443 --insecure \
        --user admin --password --output-format TSV --execute "$*" 2>&1 | grep -v WARNING; }
check() { if [ "$2" -eq 0 ]; then echo "  ✔ $1"; PASS=$((PASS+1)); else echo "  ✘ $1"; FAIL=$((FAIL+1)); fi; }
fresh() { rm -rf "$TESTDIR"; mkdir -p "$TESTDIR"; cp data/samples/demo/* "$TESTDIR"/; sed -i 's/\r$//' "$TESTDIR"/*.csv; }
load_test() { $LOADER --source demo --dir /data/inbox/_test_demo "$@" 2>&1 | grep -v Container; }
rows() { T "select count(*) from iceberg.raw.\"$1\""; }

echo "== S1. Đường đi đúng: nạp mẫu → raw → mart"
$LOADER --source demo --purge >/dev/null 2>&1
$LOADER --source demo --dir $SAMPLE 2>&1 | grep -E "NẠP|CHỐI"
[ "$(rows ext_demo__values)" = "42" ]; check "raw.ext_demo__values có 42 dòng" $?
T "select count(*) from iceberg.gov.recon_result where layer='file->raw' and status='OK' and target_table like '%ext_demo__values%'" | grep -qv '^0$'; check "đối chiếu file→raw ghi OK" $?
if [ $WITH_DBT -eq 1 ]; then
  $DBT run 2>&1 | strip | grep -q "ERROR=0"; check "dbt run không lỗi" $?
  [ "$(T "select count(*) from iceberg.dwh.fct_trang_thai_bieu where kho='demo'")" = "6" ]; check "fct_trang_thai_bieu có 6 tờ khai demo" $?
  [ "$(T "select count(*) from iceberg.dwh.fct_so_lieu_da_duyet where kho='demo'")" = "36" ]; check "fct_so_lieu_da_duyet có 36 ô (chỉ tờ đã duyệt)" $?
fi

echo "== S2. Cột thừa: vẫn nạp (cho phép mở rộng)"
fresh; sed -i '1s/$/,extra_notes/; 2,$s/$/,x/' $TESTDIR/forms.csv
load_test | grep -q "ĐÃ NẠP   forms"; check "loader nạp file có cột thừa" $?
T "select count(*) from iceberg.information_schema.columns where table_schema='raw' and table_name='ext_demo__forms' and column_name='extra_notes'" | grep -q 1; check "cột thừa nằm ở raw" $?
[ $WITH_DBT -eq 1 ] && { $DBT run --select ext_demo__report_form 2>&1 | strip | grep -q "ERROR=0"; check "adapter vẫn chạy" $?; }

echo "== S3. Thiếu cột bắt buộc: TỪ CHỐI, raw giữ nguyên, ingest_log 'rejected'"
fresh; before=$(rows ext_demo__sheets); sed -i '1s/,status//' $TESTDIR/sheets.csv
load_test | grep -q "TỪ CHỐI  sheets"; check "file thiếu cột 'status' bị từ chối" $?
[ "$(rows ext_demo__sheets)" = "$before" ]; check "raw.ext_demo__sheets giữ nguyên ($before dòng)" $?
T "select status from iceberg.gov.ingest_log where entity='sheets' order by logged_at desc limit 1" | grep -q "rejected"; check "ingest_log ghi 'rejected'" $?

echo "== S4. Sai kiểu: từ chối, nêu rõ dòng/cột"
fresh; sed -i '3s/2026-11-25/khong-phai-ngay/' $TESTDIR/sheets.csv
load_test | grep -q "dòng 3: 'period'='khong-phai-ngay' không phải date"; check "báo đúng dòng 3, cột period" $?

if [ $WITH_DBT -eq 1 ]; then
  echo "== S5. Trạng thái lạ (đúng kiểu, sai nghiệp vụ): test dbt phải bắt"
  fresh; sed -i '2s/approved/pending_review/' $TESTDIR/sheets.csv
  load_test | grep -q "ĐÃ NẠP   sheets"; check "loader nạp được (kiểu hợp lệ)" $?
  $DBT run 2>&1 >/dev/null; $DBT test 2>&1 | strip | grep -E "FAIL .*accepted_values" | grep -q trang_thai; check "accepted_values trên trang_thai FAIL" $?

  echo "== S6. Adapter lệch hợp đồng canonical: dbt phải chặn"
  cp $ADAPTER /tmp/ext_form.bak; $LOADER --source demo --dir $SAMPLE >/dev/null 2>&1
  sed -i 's/_row_number  *as sort_order/cast(_row_number as varchar) as sort_order/' $ADAPTER
  $DBT run --select ext_demo__report_form stg_report_form 2>&1 | strip | grep -qiE "contract|mismatch|cannot be|ERROR=1"; check "(a) sai kiểu cột bị chặn" $?
  cp /tmp/ext_form.bak $ADAPTER; sed -i 's/as ten_phong,/as ten_phong_sai,/' $ADAPTER
  $DBT run --select ext_demo__report_form stg_report_form 2>&1 | strip | grep -qiE "cannot be resolved|does not exist|ERROR=1"; check "(b) thiếu cột đúng tên bị chặn" $?
  cp /tmp/ext_form.bak $ADAPTER
fi

echo "== S7. Gửi lại đúng file đã nạp: bỏ qua (khử trùng sha256), raw không đổi"
$LOADER --source demo --dir $SAMPLE >/dev/null 2>&1
$LOADER --source demo --dir $SAMPLE 2>&1 | grep -q "BỎ QUA   values"; check "file trùng bị bỏ qua" $?
[ "$(rows ext_demo__values)" = "42" ]; check "raw.ext_demo__values vẫn 42 dòng" $?
T "select count(*) from iceberg.raw.ext_demo__values where _source_file is null or _sha256 is null" | grep -q '^0$'; check "mọi dòng raw có _source_file và _sha256" $?

echo "== S8. Nhiều file nhỏ → optimize gom lại"
$LOADER --source demo --purge >/dev/null 2>&1
docker exec -e LOADER_BATCH=5 -w /opt/loader ioc-airflow /opt/venv/bin/python load_files.py --source demo --dir $SAMPLE >/dev/null 2>&1
before=$(T "select count(*) from iceberg.raw.\"ext_demo__values\$files\""); T "alter table iceberg.raw.ext_demo__values execute optimize" >/dev/null
after=$(T "select count(*) from iceberg.raw.\"ext_demo__values\$files\"")
[ "$before" -gt 1 ] && [ "$after" -lt "$before" ]; check "số file dữ liệu: $before → $after" $?

echo "== Khôi phục dữ liệu sạch"
rm -rf "$TESTDIR"; $LOADER --source demo --purge >/dev/null 2>&1; $LOADER --source demo --dir $SAMPLE >/dev/null 2>&1
[ $WITH_DBT -eq 1 ] && { $DBT run 2>&1 | strip | grep -q "ERROR=0"; check "dbt run sạch sau khôi phục" $?; }

echo; echo "KẾT QUẢ: $PASS đạt, $FAIL thất bại"; [ "$FAIL" -eq 0 ]
