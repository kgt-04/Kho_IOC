{# SELECT mọi cột của relation nguồn trừ `exclude` (cột nhạy cảm), thêm cột kỹ thuật theo quy ước.
   So sánh tên không phân biệt hoa thường (Trino trả tên chữ thường). Lúc parse trả stub. #}
{% macro select_except(relation, exclude=[]) -%}
{%- if not execute -%}
select 1 as _parse_stub
{%- else -%}
{%- set ex = exclude | map('lower') | list -%}
{%- set cols = adapter.get_columns_in_relation(relation) -%}
{%- if cols | length == 0 -%}
  {{ exceptions.raise_compiler_error("Không đọc được cột của " ~ relation ~ " (kiểm tra quyền dwh_reader / gateway)") }}
{%- endif -%}
select
{%- for c in cols if c.name | lower not in ex %}
    {#- Iceberg không có kiểu JSON -> lưu chuỗi JSON chuẩn hóa (silver dùng json_parse nếu cần) #}
    {% if c.dtype | lower == 'json' %}json_format({{ adapter.quote(c.name) }}) as {{ adapter.quote(c.name) }}{% else %}{{ adapter.quote(c.name) }}{% endif %},
{%- endfor %}
    current_timestamp as _loaded_at,
    '{{ invocation_id }}' as _run_id,
    'snapshot' as _op
from {{ relation }}
{%- endif -%}
{%- endmacro %}
