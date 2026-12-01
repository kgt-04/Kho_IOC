{# SELECT mọi cột của relation trừ danh sách `exclude`; thêm _loaded_at. Dùng cho tầng raw
   để cột nhạy cảm không bao giờ được sao chép vào DWH.
   Lúc parse (execute=false) foreign table có thể chưa tồn tại -> trả stub. #}
{% macro select_except(relation, exclude=[]) -%}
{%- if not execute -%}
select 1 as _parse_stub
{%- else -%}
{%- set cols = adapter.get_columns_in_relation(relation) -%}
{%- if cols | length == 0 -%}
  {{ exceptions.raise_compiler_error("Không có cột nào cho " ~ relation ~ " — chạy `dbt run-operation import_foreign_schemas` trước.") }}
{%- endif -%}
select
{%- for c in cols if c.name not in exclude %}
    {{ adapter.quote(c.name) }},
{%- endfor %}
    current_timestamp as _loaded_at
from {{ relation }}
{%- endif -%}
{%- endmacro %}
