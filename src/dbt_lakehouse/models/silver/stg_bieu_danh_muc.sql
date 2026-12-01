{% set cols = ['kho', 'ten_bang', 'ma_bieu', 'ten_bieu', 'ma_phong', 'loai_ky', 'ky_goc'] %}
-- CANONICAL (contract enforced): danh mục biểu có số liệu phẳng: (kho, bảng) -> mã biểu.
with native as (
  select kho, bang as ten_bang, ma_bieu, ten as ten_bieu, phong as ma_phong, loai_ky, ky_goc
  from {{ ref('raw_bieu_danh_muc') }}
)
select {{ cols | join(', ') }} from native
{% if var('ext_sources', []) %}union all
{{ union_ext('bieu_danh_muc', cols) }}{% endif %}
