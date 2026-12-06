# Luồng B: file CSV/XLSX qua hợp đồng dữ liệu (nguồn thử nghiệm "demo").
# Được source bởi scripts/demo/demo.sh (dùng hàm của lib/common.sh). Chỉ đụng bảng raw ext_demo__* và data/inbox/_demo_b_*.
FLOW_TITLE="Luồng B - File CSV/XLSX: hợp đồng -> raw -> silver -> mart"
STEPS=(xem_file_va_hop_dong nap_file_hop_le tu_choi_file_sai_hop_dong gui_lai_file_trung bien_doi_silver_tu_file tao_mart_tu_file nhat_ky_va_kiem_thu)

B_SAMPLE=data/samples/demo
B_BAD=data/inbox/_demo_b_bad
B_SILVER="ext_demo__report_form ext_demo__report_sheet ext_demo__bieu_so_lieu ext_demo__bieu_danh_muc stg_report_form stg_report_sheet stg_bieu_so_lieu stg_bieu_danh_muc"
B_MART="dim_bieu fct_trang_thai_bieu fct_so_lieu_da_duyet mart_tien_do_bieu__danh_sach_bieu mart_tien_do_bieu__trang_thai_bieu mart_tien_do_bieu__so_lieu_da_duyet"

b_dbt() {
  local out rc; out=$(dbtx "$@" 2>&1); rc=$?
  grep -E " (OK|PASS|WARN|ERROR|FAIL) |Done\.|rror" <<<"$out" | tail -25
  [ $rc -eq 0 ] && grep -qE "Done\. PASS=[1-9][0-9]* .*ERROR=0" <<<"$out" || fail "dbt $1 không đạt (mã $rc)"
}
b_raw_counts() { local e; for e in forms sheets values; do printf '%s=%s ' "$e" "$(tq "select count(*) from iceberg.raw.ext_demo__$e")"; done; }
b_load_sample() { loaderx --source demo --dir /data/samples/demo; }

flow_check() {
  [ -f data/contracts/demo.yml ] && [ -f $B_SAMPLE/forms.csv ] && [ -f $B_SAMPLE/sheets.csv ] && [ -f $B_SAMPLE/values.xlsx ] \
    && ok "B: đủ hợp đồng và 3 file mẫu" || fail "B: thiếu hợp đồng hoặc file mẫu"
}

flow_reset() {
  rm -rf "$B_BAD"
  loaderx --source demo --purge && b_load_sample && b_dbt run --select $B_SILVER $B_MART \
    && ok "B: đã nạp lại mẫu gốc và dựng lại silver/mart" || fail "B: reset không đạt"
}

xem_file_va_hop_dong() {
  explain "File đầu vào và hợp đồng" "$B_SAMPLE (forms.csv, sheets.csv, values.xlsx)" "Hợp đồng data/contracts/demo.yml: tên cột + kiểu" "Quy tắc nhận/từ chối file"
  ls -l $B_SAMPLE
  head -4 $B_SAMPLE/sheets.csv
  grep -v '^#' data/contracts/demo.yml
  flow_check
}

nap_file_hop_le() {
  explain "Nạp file hợp lệ -> raw" "3 file mẫu" "loader: kiểm tra hợp đồng, băm sha256, đối chiếu số dòng" "iceberg.raw.ext_demo__* (có _source_file, _sha256)"
  note "Xóa bảng raw ext_demo__* trước để thấy lần nạp mới (file nguồn không bị đụng)."
  loaderx --source demo --purge || return 1
  local out; out=$(b_load_sample) || { echo "$out"; fail "loader trả lỗi"; return 1; }
  echo "$out"
  [ "$(grep -c 'ĐÃ NẠP' <<<"$out")" = 3 ] || { fail "không đủ 3 file được nạp"; return 1; }
  tshow "select _source_file, _sha256, count(*) as so_dong from iceberg.raw.ext_demo__forms group by 1,2 union all select _source_file, _sha256, count(*) from iceberg.raw.ext_demo__sheets group by 1,2 union all select _source_file, _sha256, count(*) from iceberg.raw.ext_demo__values group by 1,2"
  local e f sha rc=0
  for e in forms:forms.csv sheets:sheets.csv values:values.xlsx; do
    f=${e#*:}; e=${e%:*}; sha=$(sha256sum "$B_SAMPLE/$f" | cut -d' ' -f1)
    [ "$(tq "select count(*) = count_if(_sha256 = '$sha' and _source_file is not null) and count(*) > 0 from iceberg.raw.ext_demo__$e")" = true ] \
      && ok "$f: mọi dòng raw mang đúng sha256 của file trên đĩa" || { fail "$f: sha256/_source_file không khớp"; rc=1; }
  done
  return $rc
}

tu_choi_file_sai_hop_dong() {
  explain "File sai hợp đồng bị từ chối" "Bản sao sheets.csv bị làm hỏng trong $B_BAD" "loader kiểm tra tại biên" "TỪ CHỐI, raw giữ nguyên, gov.ingest_log = rejected"
  local before after out rc=0 kind
  before=$(b_raw_counts)
  for kind in thieu_cot sai_kieu; do
    rm -rf "$B_BAD"; mkdir -p "$B_BAD"; cp $B_SAMPLE/* "$B_BAD"/
    if [ $kind = thieu_cot ]; then note "Ca 1: bỏ cột bắt buộc 'status'"; sed -i '1s/,status//' "$B_BAD/sheets.csv"
    else note "Ca 2: ngày ở dòng 3 thành chữ"; sed -i '3s/[0-9]\{4\}-[0-9]\{2\}-[0-9]\{2\}/khong-phai-ngay/' "$B_BAD/sheets.csv"; fi
    out=$(loaderx --source demo --dir "/$B_BAD"); [ $? -ne 0 ] || { fail "loader không trả mã lỗi"; rc=1; }
    echo "$out" | head -12
    grep -q 'TỪ CHỐI  sheets' <<<"$out" && ok "sheets.csv bị từ chối" || { fail "file sai không bị từ chối"; rc=1; }
  done
  after=$(b_raw_counts); rm -rf "$B_BAD"
  [ "$before" = "$after" ] && ok "raw giữ nguyên: $after" || { fail "raw thay đổi: $before -> $after"; rc=1; }
  tshow "select logged_at, entity, status, substr(message,1,90) as ly_do from iceberg.gov.ingest_log where source='demo' and status='rejected' order by logged_at desc limit 2"
  return $rc
}

gui_lai_file_trung() {
  explain "Gửi lại đúng file đã nạp" "3 file mẫu (không đổi)" "loader so sha256 với raw" "BỎ QUA, không nhân đôi dữ liệu"
  local before after out
  before=$(b_raw_counts); out=$(b_load_sample) || { echo "$out"; fail "loader trả lỗi"; return 1; }
  echo "$out"; after=$(b_raw_counts)
  [ "$(grep -c 'BỎ QUA' <<<"$out")" = 3 ] && [ "$before" = "$after" ] && ok "bỏ qua cả 3 file, raw không đổi: $after" || fail "không khử trùng đúng: $before -> $after"
}

bien_doi_silver_tu_file() {
  explain "raw -> silver" "raw.ext_demo__*" "dbt: adapter ext_demo__* ánh xạ về mô hình chuẩn, hợp nhất với nguồn nội bộ" "silver.stg_report_form/sheet, stg_bieu_so_lieu, stg_bieu_danh_muc"
  b_dbt run --select $B_SILVER || return 1
  local r s; r=$(tq "select count(*) from iceberg.raw.ext_demo__sheets"); s=$(tq "select count(*) from iceberg.silver.stg_report_sheet where kho='demo'")
  tshow "select kho, ky, trang_thai, nguon_tao from iceberg.silver.stg_report_sheet where kho='demo' order by ky limit 8"
  [ -n "$r" ] && [ "$r" -gt 0 ] && [ "$r" = "$s" ] && ok "tờ khai: raw $r = silver $s" || fail "lệch tờ khai: raw $r, silver $s"
}

tao_mart_tu_file() {
  explain "silver -> dwh -> mart" "silver (kho='demo')" "dbt: dim_bieu, fct_trang_thai_bieu, fct_so_lieu_da_duyet" "mart_tien_do_bieu.*"
  b_dbt run --select $B_MART || return 1
  tshow "select ma_bieu, ky, trang_thai, da_duyet from iceberg.mart_tien_do_bieu.trang_thai_bieu where kho='demo' order by 1,2"
  local sh ms o mo
  sh=$(tq "select count(*) from iceberg.raw.ext_demo__sheets")
  ms=$(tq "select count(*) from iceberg.mart_tien_do_bieu.trang_thai_bieu where kho='demo'")
  o=$(tq "select count(*) from iceberg.raw.ext_demo__values v join iceberg.raw.ext_demo__sheets s on s.form_code=v.form_code and s.period=v.period where lower(s.status)='approved' and nullif(v.value,'') is not null")
  mo=$(tq "select count(*) from iceberg.mart_tien_do_bieu.so_lieu_da_duyet where kho='demo'")
  [ -n "$sh" ] && [ "$sh" -gt 0 ] && [ "$sh" = "$ms" ] && [ "$o" = "$mo" ] && [ "$o" -gt 0 ] \
    && ok "mart: $ms tờ khai (= raw), $mo ô số liệu (= ô của tờ đã duyệt ở raw)" || fail "lệch: tờ khai raw $sh/mart $ms; ô duyệt raw $o/mart $mo"
}

nhat_ky_va_kiem_thu() {
  explain "Nhật ký và kiểm thử" "chuỗi model của luồng file" "dbt test + gov.ingest_log, gov.recon_result" "Truy vết được từng file"
  local rc=0
  b_dbt test --select $B_SILVER $B_MART || rc=1
  tshow "select logged_at, entity, file, row_count, status, substr(sha256,1,12) as sha256 from iceberg.gov.ingest_log where source='demo' order by logged_at desc limit 9"
  tshow "select checked_at, target_table, src_rows, tgt_rows, status from iceberg.gov.recon_result where target_table like '%ext_demo__%' order by checked_at desc limit 3"
  [ "$(tq "select count(distinct status) from iceberg.gov.ingest_log where source='demo' and status in ('loaded','duplicate','rejected')")" = 3 ] \
    && ok "ingest_log có đủ loaded / duplicate / rejected" || { fail "ingest_log thiếu trạng thái"; rc=1; }
  return $rc
}
