#!/usr/bin/env bash
# ==============================================================================
# Kiểm thử luồng nguồn ngoài (CSV/XLSX): đường đi đúng + 5 kịch bản lỗi/drift.
# Yêu cầu: dwh-postgres đang chạy, silver/gold đã build ít nhất 1 lần. Chạy từ thư mục gốc repo:
#   bash scripts/dwh/test-external-source.sh
# Cuối cùng khôi phục dữ liệu sạch và build lại, nên an toàn để chạy lặp lại.
# ==============================================================================
# Không dùng pipefail: `grep -q` thoát sớm sẽ làm đường ống báo lỗi giả.
set -u
set -a; . ./.env; set +a

LOADER="docker compose --profile tools run --rm -T loader"
DBT="docker compose --profile tools run --rm -T dbt"
SAMPLE=/data/samples/demo
TESTDIR=data/inbox/_test_demo
PSQL="docker exec -i ioc-dwh-pg psql -U dwh -d ioc_dwh -At"
PASS=0; FAIL=0
strip() { sed 's/\x1b\[[0-9;]*m//g'; }
check() { # check "mô tả" <mã thoát 0 = đạt>
  if [ "$2" -eq 0 ]; then echo "  ✔ $1"; PASS=$((PASS+1)); else echo "  ✘ $1"; FAIL=$((FAIL+1)); fi; }
fresh() { rm -rf "$TESTDIR"; mkdir -p "$TESTDIR"; cp data/samples/demo/* "$TESTDIR"/; sed -i 's/\r$//' "$TESTDIR"/*.csv; }  # bỏ CRLF để sed thao tác đúng
load_test() { $LOADER --source demo --dir /data/inbox/_test_demo 2>&1 | grep -v Container; }
rows() { $PSQL -c "select count(*) from raw.$1"; }

echo "== S1. Đường đi đúng: nạp mẫu, build, có dữ liệu ở mart"
$LOADER --source demo --dir $SAMPLE 2>&1 | grep -v Container
$DBT build --exclude path:models/raw 2>&1 | strip | grep -q "ERROR=0"; check "dbt build không lỗi" $?
[ "$($PSQL -c "select count(*) from gold.fct_trang_thai_bieu where kho='demo'")" = "6" ]; check "fct_trang_thai_bieu có 6 tờ khai demo" $?
[ "$($PSQL -c "select count(*) from gold.fct_so_lieu_da_duyet where kho='demo'")" = "36" ]; check "fct_so_lieu_da_duyet có 36 ô (chỉ tờ đã duyệt)" $?

echo "== S2. Cột thừa trong file nguồn: phải vẫn chạy (cho phép mở rộng)"
fresh; sed -i '1s/$/,extra_notes/; 2,$s/$/,x/' $TESTDIR/forms.csv
OUT=$(load_test); echo "$OUT" | grep -q "ĐÃ NẠP   forms"; check "loader nạp file có cột thừa" $?
$PSQL -c "select count(*) from information_schema.columns where table_schema='raw' and table_name='ext_demo__forms' and column_name='extra_notes'" | grep -q 1; check "cột thừa nằm ở raw, không ảnh hưởng silver" $?
$DBT build --select ext_demo__report_form 2>&1 | strip | grep -q "ERROR=0"; check "adapter vẫn build" $?

echo "== S3. Thiếu cột bắt buộc: loader TỪ CHỐI, raw cũ được giữ"
fresh; before=$(rows ext_demo__sheets); sed -i '1s/,status//' $TESTDIR/sheets.csv
OUT=$(load_test); echo "$OUT" | grep -q "TỪ CHỐI  sheets"; check "file thiếu cột 'status' bị từ chối" $?
[ "$(rows ext_demo__sheets)" = "$before" ]; check "raw.ext_demo__sheets giữ nguyên ($before dòng)" $?
$PSQL -c "select status from raw.ext_load_log where entity='sheets' order by id desc limit 1" | grep -q rejected; check "ghi 'rejected' vào ext_load_log" $?

echo "== S4. Sai kiểu dữ liệu: bị từ chối, nêu rõ dòng/cột"
fresh; sed -i '3s/2026-11-25/khong-phai-ngay/' $TESTDIR/sheets.csv
OUT=$(load_test); echo "$OUT" | grep -q "dòng 3: 'period'='khong-phai-ngay' không phải date"; check "báo đúng dòng 3, cột period" $?

echo "== S5. Giá trị trạng thái lạ (hợp lệ về kiểu, sai về nghiệp vụ): test dbt phải bắt"
fresh; sed -i '2s/approved/pending_review/' $TESTDIR/sheets.csv
OUT=$(load_test); echo "$OUT" | grep -q "ĐÃ NẠP   sheets"; check "loader nạp được (kiểu hợp lệ)" $?
$DBT build --exclude path:models/raw 2>&1 | strip | grep -E "FAIL .*accepted_values" | grep -q trang_thai; check "accepted_values trên trang_thai FAIL" $?

echo "== S6. Adapter lệch hợp đồng canonical: dbt phải chặn (không để dữ liệu sai lọt vào gold)"
ADAPTER=src/dbt/models/silver/external/ext_demo__report_form.sql
cp $ADAPTER /tmp/ext_form.bak
$LOADER --source demo --dir $SAMPLE >/dev/null 2>&1
# (a) sai kiểu cột: integer -> text
sed -i 's/_row_number::integer  *as sort_order/_row_number::text as sort_order/' $ADAPTER
$DBT build --select ext_demo__report_form stg_report_form 2>&1 | strip | grep -qE "ERROR=1.*|cannot be matched|contract"; check "(a) sai kiểu cột bị chặn" $?
cp /tmp/ext_form.bak $ADAPTER
# (b) đổi tên cột canonical -> adapter thiếu cột đúng tên
sed -i 's/as ten_phong,/as ten_phong_sai,/' $ADAPTER
$DBT build --select ext_demo__report_form stg_report_form 2>&1 | strip | grep -qE "does not exist"; check "(b) thiếu cột đúng tên bị chặn ('does not exist')" $?
cp /tmp/ext_form.bak $ADAPTER
# (c) adapter xuất cột SAI THỨ TỰ (cùng tên/kiểu): UNION theo vị trí trước đây sẽ lẫn mã biểu với tên biểu
python3 - "$ADAPTER" <<'PY'
import re, sys
p = sys.argv[1]; s = open(p, encoding="utf-8").read()
a = re.search(r"^.*as ma_bieu,\n", s, re.M).group(0)
b = re.search(r"^.*as ten_bieu,\n", s, re.M).group(0)
s = s.replace(a, "@@A@@").replace(b, a).replace("@@A@@", b)  # hoán đổi VỊ TRÍ hai dòng, giữ nguyên tên cột
open(p, "w", encoding="utf-8").write(s)
PY
$DBT build --select ext_demo__report_form stg_report_form 2>&1 | strip | grep -q "ERROR=0"; check "(c) build chạy (chọn cột theo tên, không theo vị trí)" $?
[ "$($PSQL -c "select count(*) from silver.stg_report_form where kho='demo' and ma_bieu like 'DM-%' and ten_bieu like 'Test report%'")" = "2" ]; check "(c) dữ liệu vẫn ĐÚNG: ma_bieu là mã, ten_bieu là tên" $?
cp /tmp/ext_form.bak $ADAPTER

echo "== Khôi phục dữ liệu sạch và build lại"
rm -rf "$TESTDIR"; $LOADER --source demo --dir $SAMPLE 2>&1 | grep -v Container
$DBT build --exclude path:models/raw 2>&1 | strip | grep -q "ERROR=0"; check "build sạch sau khi khôi phục" $?

echo; echo "KẾT QUẢ: $PASS đạt, $FAIL thất bại"; [ "$FAIL" -eq 0 ]
