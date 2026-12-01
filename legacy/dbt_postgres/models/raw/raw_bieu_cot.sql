{{ config(materialized='table') }}
{# Danh mục cột biểu phẳng (ioc_<kho>_bieu._cot): tên cột phẳng -> key gốc, nhãn header. Cột thiếu -> NULL. #}
{% for kho in var('kho_bieu') %}
{% set rel = source('src_ioc_' ~ kho ~ '_bieu', '_cot') %}
{% set have = adapter.get_columns_in_relation(rel) | map(attribute='name') | list %}
select '{{ kho }}'::text as kho, c.bang, c.cot,
       {{ 'c.key_goc' if 'key_goc' in have else 'null::text' }} as key_goc,
       c.nhan,
       {{ 'c.kieu' if 'kieu' in have else 'null::text' }} as kieu,
       c.thu_tu, current_timestamp as _loaded_at
from {{ rel }} c
{% if not loop.last %}union all{% endif %}
{% endfor %}
