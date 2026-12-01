-- Tiến độ nhập / trình / duyệt: 1 dòng / (kho, biểu, kỳ).
select
    s.sheet_key, s.kho, s.form_key, b.ma_bieu, b.ten_bieu, b.ma_phong, b.ten_phong,
    s.ky, s.ngay_ky, s.trang_thai,
    s.nguon_tao, s.current_version, s.approved_version,
    s.submitted_at_utc, s.submitted_by, s.approved_at_utc, s.approved_by, s.returned_at_utc, s.returned_by,
    s.updated_at_utc,
    extract(epoch from (s.approved_at_utc - s.submitted_at_utc)) / 3600.0 as gio_tu_trinh_den_duyet,
    (s.trang_thai = 'da_duyet')          as da_duyet,
    (s.trang_thai = 'tra_lai')           as bi_tra_lai,
    (s.trang_thai = 'cho_duyet')         as cho_duyet
from {{ ref('stg_report_sheet') }} s
left join {{ ref('dim_bieu') }} b on b.form_key = s.form_key
