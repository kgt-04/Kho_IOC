{{ config(alias='bieu__cot') }}
{# Danh mục cột biểu phẳng (ioc_<kho>_bieu._cot): tên cột phẳng -> key gốc, nhãn header. Cột thiếu -> NULL. #}
{% for kho in var('kho_bieu') %}
{%- set rel = api.Relation.create(database='src_ioc', schema='ioc_' ~ kho ~ '_bieu', identifier='_cot') -%}
{%- set have = adapter.get_columns_in_relation(rel) | map(attribute='name') | list if execute else [] -%}
select cast('{{ kho }}' as varchar) as kho, bang, cot,
       {{ 'key_goc' if 'key_goc' in have else 'cast(null as varchar)' }} as key_goc,
       nhan,
       {{ 'kieu' if 'kieu' in have else 'cast(null as varchar)' }} as kieu,
       thu_tu,
       current_timestamp as _loaded_at, '{{ invocation_id }}' as _run_id, 'snapshot' as _op
from {{ rel }}
{% if not loop.last %}union all{% endif %}
{% endfor %}
