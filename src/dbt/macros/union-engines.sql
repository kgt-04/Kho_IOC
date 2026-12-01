{# Hợp nhất 1 bảng report_* của 6 engine (public = kho stc) thành 1 relation có cột `kho`.
   Chọn cột theo TÊN nên không phụ thuộc thứ tự cột giữa các schema. #}
{% macro union_engines(table, cols) -%}
{% for e in var('kho_engines') %}
select '{{ 'stc' if e == 'public' else e }}'::text as kho, {{ cols | join(', ') }}
from {{ ref('raw_' ~ e ~ '__' ~ table) }}
{% if not loop.last %}union all{% endif %}
{% endfor %}
{%- endmacro %}
