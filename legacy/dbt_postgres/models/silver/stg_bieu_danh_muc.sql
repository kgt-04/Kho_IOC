{% set cols = ['kho', 'ten_bang', 'ma_bieu', 'ten_bieu', 'ma_phong', 'loai_ky', 'ky_goc'] %}
-- CANONICAL (dbt contract): danh mục biểu có số liệu phẳng: (kho, bảng) -> mã biểu.
with native as (
  select kho::text as kho, bang::text as ten_bang, ma_bieu::text as ma_bieu, ten::text as ten_bieu,
         phong::text as ma_phong, loai_ky::text as loai_ky, ky_goc::text as ky_goc
  from {{ ref('raw_bieu_danh_muc') }}
)
select {{ cols | join(', ') }} from native
{% if var('ext_sources', []) %}union all
{{ union_ext('bieu_danh_muc', cols) }}{% endif %}
