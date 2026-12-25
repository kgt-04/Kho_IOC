{{ config(alias='ket_qua_tong_hop') }}
-- Tổng hợp mọi kiểm tra DQ tại thời điểm chạy: 1 dòng / kiểm tra.
{% set checks = [
  ('acl_mo_coi',                    'dq_acl_mo_coi',                    'stg_report_form_acl', 'cao'),
  ('han_nop_mo_coi',                'dq_han_nop_mo_coi',                'stg_report_han_nop',  'trung_binh'),
  ('sheet_da_duyet_thieu_so_lieu',  'dq_sheet_da_duyet_thieu_so_lieu',  'fct_trang_thai_bieu', 'cao'),
  ('sheet_thieu_trang_thai',        'dq_sheet_thieu_trang_thai',        'stg_report_sheet',    'thap'),
  ('bieu_trung_ma', 'dq_bieu_trung_ma', 'dim_bieu', 'cao'),
  ('sheet_trung_khoa', 'dq_sheet_trung_khoa', 'stg_report_sheet', 'cao'),
  ('acl_trung', 'dq_acl_trung', 'stg_report_form_acl', 'thap'),
  ('fct_trang_thai_trung', 'dq_fct_trang_thai_trung', 'fct_trang_thai_bieu', 'cao'),
  ('bieu_thieu_truong', 'dq_bieu_thieu_truong', 'dim_bieu', 'cao'),
  ('sheet_thieu_truong', 'dq_sheet_thieu_truong', 'stg_report_sheet', 'trung_binh'),
  ('bieu_han_nop_khong_phat_sinh', 'dq_bieu_han_nop_khong_phat_sinh', 'stg_report_han_nop', 'trung_binh'),
  ('sheet_lech_bieu', 'dq_sheet_lech_bieu', 'stg_report_sheet', 'cao'),
  ('ma_trang_thai_la', 'dq_ma_trang_thai_la', 'stg_report_sheet', 'cao'),
  ('ma_ky_lech', 'dq_ma_ky_lech', 'stg_report_sheet', 'trung_binh'),
  ('loai_ky_ngoai_danh_muc', 'dq_loai_ky_ngoai_danh_muc', 'dim_bieu', 'thap'),
  ('kho_ngoai_danh_muc', 'dq_kho_ngoai_danh_muc', 'stg_report_sheet', 'trung_binh'),
] %}
{% for name, model, base, sev in checks %}
select cast('{{ name }}' as varchar) as kiem_tra, cast('{{ sev }}' as varchar) as muc_do,
       (select count(*) from {{ ref(model) }}) as so_dong_loi,
       (select count(*) from {{ ref(base) }})  as tong_dong,
       current_timestamp as chay_luc
{% if not loop.last %}union all{% endif %}
{% endfor %}
