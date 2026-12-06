{#
  Dùng đúng tên schema khai báo (raw/silver/dwh/mart_*), không ghép tiền tố target schema. Hai biến đổi hướng ghi:
    --vars '{dryrun: true}'  mọi model/seed ghi vào dryrun_<schema> (scripts/tools/dbt-dry-run.sh), không đụng bảng thật
    --vars '{wap: true}'     model mart ghi vào audit_<schema> (user `bi` không đọc được); công bố bằng publish_marts
#}
{% macro generate_schema_name(custom_schema_name, node) -%}
  {%- set name = target.schema if custom_schema_name is none else custom_schema_name | trim -%}
  {%- if var('dryrun', false) -%}dryrun_{{ name }}
  {%- elif var('wap', false) and node.resource_type == 'model' and name.startswith('mart_') -%}audit_{{ name }}
  {%- else -%}{{ name }}{%- endif -%}
{%- endmacro %}
