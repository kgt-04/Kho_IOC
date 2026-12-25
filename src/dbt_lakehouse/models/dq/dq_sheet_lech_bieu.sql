{{ config(alias='sheet_lech_bieu') }}
-- LỆCH MÃ: tờ khai trỏ tới form_key không có trong danh mục biểu (dim_bieu). Mỗi dòng là một lỗi.
select s.sheet_key, s.kho, s.form_key, s.ky, s.trang_thai, s.nguon_tao
from {{ ref('stg_report_sheet') }} s
left join {{ ref('dim_bieu') }} b on b.form_key = s.form_key
where b.form_key is null
