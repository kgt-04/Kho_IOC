# Luồng A: DB nghiệp vụ IOC (batch). Chuỗi tuyến tính nhỏ: phản ánh hiện trường.
# Được source bởi scripts/demo/demo.sh (dùng hàm của lib/common.sh). Chỉ ĐỌC nguồn qua catalog src_ioc.
FLOW_TITLE="Luồng A - DB nghiệp vụ IOC (batch): phản ánh hiện trường"
STEPS=(xem_nguon_ioc nap_raw_tu_nguon bien_doi_silver tao_dwh tao_mart doi_chieu_va_kiem_thu mo_giao_dien)

A_SRC=src_ioc.ioc_dieu_hanh.phan_anh
A_RAW=iceberg.raw.ioc_dieu_hanh__phan_anh
A_SILVER=iceberg.silver.stg_dieu_hanh_phan_anh
A_DWH=iceberg.dwh.fct_phan_anh
A_MART=iceberg.mart_dieu_hanh.phan_anh
A_MODELS="raw_ioc_dieu_hanh__phan_anh stg_dieu_hanh_phan_anh fct_phan_anh mart_dieu_hanh__phan_anh"

# Chạy dbt, chỉ in dòng đáng xem; đạt khi mã 0, ERROR=0 và có ít nhất 1 node
a_dbt() {
  local out rc; out=$(dbtx "$@" 2>&1); rc=$?
  grep -E " (OK|PASS|WARN|ERROR|FAIL) |Done\.|rror" <<<"$out" | tail -25
  [ $rc -eq 0 ] && grep -qE "Done\. PASS=[1-9][0-9]* .*ERROR=0" <<<"$out" || fail "dbt $1 không đạt (mã $rc)"
}
# Số dòng bảng đích phải bằng bảng trước đó
a_khop() {  # a_khop <bảng trước> <bảng sau>
  local x y; x=$(tq "select count(*) from $1"); y=$(tq "select count(*) from $2")
  [ -n "$x" ] && [ "$x" -gt 0 ] && [ "$x" = "$y" ] && ok "số dòng khớp: $1 = $x, $2 = $y" || fail "lệch số dòng: $1 = ${x:-lỗi}, $2 = ${y:-lỗi}"
}

flow_check() {
  [ "$(tq "select 1 from $A_SRC limit 1")" = 1 ] && ok "A: đọc được nguồn $A_SRC" || fail "A: không đọc được $A_SRC"
}

xem_nguon_ioc() {
  explain "Bằng chứng ở nguồn (chỉ đọc)" "PostgreSQL ioc_laocai, schema ioc_dieu_hanh" "Trino catalog src_ioc, chỉ SELECT" "Số dòng và phân bố trạng thái tại nguồn"
  tshow "select count(*) as so_dong, min(thoi_diem_tiep_nhan_utc) as tu_ngay, max(thoi_diem_tiep_nhan_utc) as den_ngay from $A_SRC"
  tshow "select trang_thai, count(*) as so_phan_anh from $A_SRC group by 1 order by 2 desc limit 8"
  local n; n=$(tq "select count(*) from $A_SRC")
  [ -n "$n" ] && [ "$n" -gt 0 ] && ok "nguồn có $n phản ánh" || fail "nguồn rỗng hoặc không đọc được"
}

nap_raw_tu_nguon() {
  explain "Nạp nguồn -> raw" "$A_SRC" "dbt-trino (kèm đối chiếu số dòng, chữ ký bảng, mẫu khóa)" "$A_RAW (Iceberg trên SeaweedFS)"
  a_dbt run --select raw_ioc_dieu_hanh__phan_anh || return 1
  a_khop "$A_SRC" "$A_RAW"
}

bien_doi_silver() {
  explain "raw -> silver" "$A_RAW" "dbt: chọn và đổi tên cột chuẩn" "$A_SILVER"
  a_dbt run --select stg_dieu_hanh_phan_anh || return 1
  a_khop "$A_RAW" "$A_SILVER"
}

tao_dwh() {
  explain "silver -> dwh" "$A_SILVER" "dbt: tính giờ xử lý, cờ xử lý trễ" "$A_DWH"
  a_dbt run --select fct_phan_anh || return 1
  tshow "select count(*) as so_dong, count(gio_xu_ly) as da_xu_ly, round(avg(gio_xu_ly),1) as gio_xu_ly_tb, count_if(xu_ly_tre) as xu_ly_tre from $A_DWH"
  a_khop "$A_SILVER" "$A_DWH"
}

tao_mart() {
  explain "dwh -> mart" "$A_DWH" "dbt: công bố bảng cho BI" "$A_MART"
  a_dbt run --select mart_dieu_hanh__phan_anh || return 1
  tshow "select linh_vuc, count(*) as so_phan_anh, count_if(xu_ly_tre) as xu_ly_tre from $A_MART group by 1 order by 2 desc limit 5"
  a_khop "$A_DWH" "$A_MART"
}

doi_chieu_va_kiem_thu() {
  explain "Đối chiếu và kiểm thử" "4 model của chuỗi" "dbt test + test governance (đối chiếu, cấm cột PII)" "gov.recon_result, gov.run_log"
  local rc=0 st
  a_dbt test --select $A_MODELS assert_recon_latest_ok assert_no_pii_columns || rc=1
  tshow "select checked_at, layer, target_table, src_rows, tgt_rows, sample_k, sample_match, status from iceberg.gov.recon_result where target_table like '%ioc_dieu_hanh__phan_anh%' order by checked_at desc limit 3"
  tshow "select logged_at, command, resource_type, status, node_id from iceberg.gov.run_log where node_id like '%phan_anh%' order by logged_at desc limit 6"
  st=$(tq "select status from iceberg.gov.recon_result where target_table like '%ioc_dieu_hanh__phan_anh%' order by checked_at desc limit 1")
  [ "$st" = OK ] && ok "đối chiếu nguồn -> raw mới nhất: OK" || { fail "đối chiếu mới nhất: ${st:-không có}"; rc=1; }
  a_khop "$A_SRC" "$A_MART" || rc=1
  return $rc
}

mo_giao_dien() {
  explain "Trình diễn trên giao diện" "mart và metadata" "Superset, Airflow, OpenMetadata" "Mở trên trình duyệt"
  local rc=0 name url code
  while read -r name url; do
    code=$(curl -s -o /dev/null -L -m 15 -w '%{http_code}' "$url")
    [ "$code" = 200 ] && ok "$name: $url" || { fail "$name: $url (HTTP $code)"; rc=1; }
  done <<'URLS'
Superset http://localhost:8088
Airflow http://localhost:8085
OpenMetadata-lineage http://localhost:8585
URLS
  note "OpenMetadata: tìm bảng mart_dieu_hanh.phan_anh -> tab Lineage (bước này chỉ kiểm tra trang mở được, không kiểm tra đồ thị)."
  return $rc
}
