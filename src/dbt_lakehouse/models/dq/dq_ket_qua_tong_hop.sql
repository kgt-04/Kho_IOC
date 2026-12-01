{{ config(alias='ket_qua_tong_hop') }}
-- Tổng hợp mọi kiểm tra DQ tại thời điểm chạy: 1 dòng / kiểm tra.
{% set checks = [
  ('acl_mo_coi',                    'dq_acl_mo_coi',                    'stg_report_form_acl', 'cao'),
  ('han_nop_mo_coi',                'dq_han_nop_mo_coi',                'stg_report_han_nop',  'trung_binh'),
  ('sheet_da_duyet_thieu_so_lieu',  'dq_sheet_da_duyet_thieu_so_lieu',  'fct_trang_thai_bieu', 'cao'),
  ('sheet_thieu_trang_thai',        'dq_sheet_thieu_trang_thai',        'stg_report_sheet',    'thap'),
] %}
{% for name, model, base, sev in checks %}
select cast('{{ name }}' as varchar) as kiem_tra, cast('{{ sev }}' as varchar) as muc_do,
       (select count(*) from {{ ref(model) }}) as so_dong_loi,
       (select count(*) from {{ ref(base) }})  as tong_dong,
       current_timestamp as chay_luc
{% if not loop.last %}union all{% endif %}
{% endfor %}
