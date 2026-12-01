{{ config(alias='bieu__danh_muc') }}
{# Danh mục biểu phẳng mọi kho (ioc_<kho>_bieu._bieu). Cột thiếu ở kho nào (vd ttcntt) -> NULL. #}
{% for kho in var('kho_bieu') %}
{%- set rel = api.Relation.create(database='src_ioc', schema='ioc_' ~ kho ~ '_bieu', identifier='_bieu') -%}
{%- set have = adapter.get_columns_in_relation(rel) | map(attribute='name') | list if execute else [] -%}
select cast('{{ kho }}' as varchar) as kho, bang, ma_bieu, ten, phong, loai_ky,
       {{ 'ky_goc' if 'ky_goc' in have else 'cast(null as varchar)' }} as ky_goc,
       {{ 'loai_ky_cho_phep' if 'loai_ky_cho_phep' in have else 'cast(null as varchar)' }} as loai_ky_cho_phep,
       current_timestamp as _loaded_at, '{{ invocation_id }}' as _run_id, 'snapshot' as _op
from {{ rel }}
{% if not loop.last %}union all{% endif %}
{% endfor %}
