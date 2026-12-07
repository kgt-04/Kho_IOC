{# Hợp nhất 1 bảng report_* của 6 engine (public = kho stc) thành 1 relation có cột `kho`.
   Chọn cột theo TÊN nên không phụ thuộc thứ tự cột giữa các schema. #}
{# Kho 'public' + bảng có CDC (var cdc_tables): đọc trạng thái hiện tại raw_cdc_state_*, không đọc bản batch. #}
{% macro union_engines(table, cols) -%}
{% for e in var('kho_engines') %}
select cast('{{ 'stc' if e == 'public' else e }}' as varchar) as kho, {{ cols | join(', ') }}
from {{ ref('raw_cdc_state_ioc_public__' ~ table) if (e == 'public' and var('cdc_enabled', false) and table in var('cdc_tables', [])) else ref('raw_' ~ e ~ '__' ~ table) }}
{% if not loop.last %}union all{% endif %}
{% endfor %}
{%- endmacro %}

{# Hợp nhất adapter của các nguồn ngoài (var ext_sources) cho 1 thực thể canonical.
   Chọn cột THEO TÊN theo danh sách canonical (UNION ALL ghép theo vị trí -> tránh lẫn cột cùng kiểu). #}
{% macro union_ext(entity, cols) -%}
{% for s in var('ext_sources', []) %}
select {{ cols | join(', ') }} from {{ ref('ext_' ~ s ~ '__' ~ entity) }}
{% if not loop.last %}union all{% endif %}
{% endfor %}
{%- endmacro %}


{# Tương đương Postgres md5(x)::uuid: md5 hex chữ thường, chèn gạch nối 8-4-4-4-12 rồi cast uuid #}
{% macro md5_uuid(expr) -%}
cast(regexp_replace(lower(to_hex(md5(to_utf8({{ expr }})))), '^(.{8})(.{4})(.{4})(.{4})(.{12})$', '$1-$2-$3-$4-$5') as uuid)
{%- endmacro %}

{# Tương đương Postgres md5(x) (chuỗi hex chữ thường) #}
{% macro md5_hex(expr) -%}
lower(to_hex(md5(to_utf8({{ expr }}))))
{%- endmacro %}

{# Số giờ (double) giữa 2 timestamp, giữ phần lẻ như extract(epoch)/3600 của Postgres #}
{% macro hours_between(a, b) -%}
cast(date_diff('millisecond', {{ a }}, {{ b }}) as double) / 3600000.0
{%- endmacro %}
