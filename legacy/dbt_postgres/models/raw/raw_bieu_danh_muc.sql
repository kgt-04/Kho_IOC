{{ config(materialized='table') }}
{# Danh mục biểu phẳng của mọi kho (ioc_<kho>_bieu._bieu). Cột thiếu ở kho nào (vd ttcntt) -> NULL. #}
{% for kho in var('kho_bieu') %}
{% set rel = source('src_ioc_' ~ kho ~ '_bieu', '_bieu') %}
{% set have = adapter.get_columns_in_relation(rel) | map(attribute='name') | list %}
select '{{ kho }}'::text as kho, b.bang, b.ma_bieu, b.ten, b.phong, b.loai_ky,
       {{ 'b.ky_goc' if 'ky_goc' in have else 'null::text' }} as ky_goc,
       {{ 'b.loai_ky_cho_phep' if 'loai_ky_cho_phep' in have else 'null::text' }} as loai_ky_cho_phep,
       current_timestamp as _loaded_at
from {{ rel }} b
{% if not loop.last %}union all{% endif %}
{% endfor %}
