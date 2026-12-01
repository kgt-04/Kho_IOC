{{ config(alias='han_nop_mo_coi') }}
-- Quy tắc hạn nộp có mã biểu không tồn tại ở kho tương ứng.
select h.han_nop_id, h.kho, h.ma_bieu, h.chu_ky, h.dang_bat, h.hieu_luc_tu
from {{ ref('stg_report_han_nop') }} h
left join {{ ref('dim_bieu') }} b on b.kho = h.kho and b.ma_bieu = h.ma_bieu
where b.form_key is null
