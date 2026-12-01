{% set cols = ['form_key', 'kho', 'form_id', 'ma_bieu', 'ma_hien_thi', 'ten_bieu', 'ma_phong', 'ten_phong', 'ma_nhom', 'ten_nhom', 'don_vi_tinh', 'loai_bieu', 'loai_ky', 'ky_goc', 'is_free', 'sort_order', 'da_khoa', 'da_ngung', 'ten_bang_phang', 'created_at_utc', 'updated_at_utc'] %}
-- CANONICAL (contract enforced, xem _schema.yml): định nghĩa biểu mọi kho = 6 engine nội bộ ∪ nguồn ngoài.
with u as (
  {{ union_engines('report_form', ['id','code','display_code','name','dept_code','dept_name','group_code','group_name',
     'unit','kind','period_type','base_period','is_free','sort_order','created_at_utc','updated_at_utc',
     'locked_at_utc','ngung_at_utc']) }}
),
native as (
  select
      kho || ':' || cast(id as varchar)                    as form_key,
      kho,
      id                                                   as form_id,
      code                                                 as ma_bieu,
      display_code                                         as ma_hien_thi,
      name                                                 as ten_bieu,
      dept_code                                            as ma_phong,
      dept_name                                            as ten_phong,
      group_code                                           as ma_nhom,
      group_name                                           as ten_nhom,
      unit                                                 as don_vi_tinh,
      kind                                                 as loai_bieu,
      period_type                                          as loai_ky,
      base_period                                          as ky_goc,
      is_free,
      sort_order,
      (locked_at_utc is not null)                          as da_khoa,
      (ngung_at_utc is not null)                           as da_ngung,
      -- tên bảng phẳng ở ioc_<kho>_bieu (VP-01-3 -> vp_01_3)
      lower(replace(code, '-', '_'))                       as ten_bang_phang,
      cast(created_at_utc as timestamp(6))                 as created_at_utc,
      cast(updated_at_utc as timestamp(6))                 as updated_at_utc
  from u
)
select {{ cols | join(', ') }} from native
{% if var('ext_sources', []) %}union all
{{ union_ext('report_form', cols) }}{% endif %}
