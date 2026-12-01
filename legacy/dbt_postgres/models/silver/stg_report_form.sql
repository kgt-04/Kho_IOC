{% set cols = ['form_key', 'kho', 'form_id', 'ma_bieu', 'ma_hien_thi', 'ten_bieu', 'ma_phong', 'ten_phong', 'ma_nhom', 'ten_nhom', 'don_vi_tinh', 'loai_bieu', 'loai_ky', 'ky_goc', 'is_free', 'sort_order', 'da_khoa', 'da_ngung', 'ten_bang_phang', 'created_at_utc', 'updated_at_utc'] %}
-- CANONICAL (hợp đồng ép bởi dbt contract, xem _schema.yml): định nghĩa biểu của mọi kho.
-- Nguồn: 6 engine nội bộ (public = stc + 5 kho) ∪ các nguồn ngoài (var ext_sources, qua adapter ext_*).
with u as (
  {{ union_engines('report_form', ['id','code','display_code','name','dept_code','dept_name','group_code','group_name',
     'unit','kind','period_type','base_period','is_free','sort_order','created_at_utc','updated_at_utc',
     'lock_reason','locked_at_utc','locked_by','ngung_at_utc']) }}
),
native as (
  select
      (kho || ':' || id::text)::text            as form_key,
      kho::text                                 as kho,
      id                                        as form_id,
      code::text                                as ma_bieu,
      display_code::text                        as ma_hien_thi,
      name::text                                as ten_bieu,
      dept_code::text                           as ma_phong,
      dept_name::text                           as ten_phong,
      group_code::text                          as ma_nhom,
      group_name::text                          as ten_nhom,
      unit::text                                as don_vi_tinh,
      kind::text                                as loai_bieu,
      period_type::text                         as loai_ky,
      base_period::text                         as ky_goc,
      is_free,
      sort_order::integer                       as sort_order,
      (locked_at_utc is not null)               as da_khoa,
      (ngung_at_utc is not null)                as da_ngung,
      -- tên bảng phẳng tương ứng ở ioc_<kho>_bieu (quy ước: VP-01-3 -> vp_01_3)
      lower(replace(code, '-', '_'))::text      as ten_bang_phang,
      created_at_utc::timestamp                 as created_at_utc,
      updated_at_utc::timestamp                 as updated_at_utc
  from u
)
select {{ cols | join(', ') }} from native
{% if var('ext_sources', []) %}union all
{{ union_ext('report_form', cols) }}{% endif %}
