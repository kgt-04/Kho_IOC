{# Dùng đúng tên schema khai báo (crawl_silver), không ghép với schema mặc định của profile. #}
{% macro generate_schema_name(custom_schema_name, node) -%}
  {{ target.schema if custom_schema_name is none else custom_schema_name | trim }}
{%- endmacro %}
