{# Dọn mọi schema tiền tố dryrun_ (chỉ tiền tố này). Gọi bởi scripts/tools/dbt-dry-run.sh. #}
{% macro drop_dryrun_schemas() %}
  {%- if not execute -%}{{ return('') }}{%- endif -%}
  {%- set r = run_query("select schema_name from " ~ target.database ~ ".information_schema.schemata where schema_name like 'dryrun\\_%' escape '\\'") -%}
  {%- for s in r.columns[0].values() if s.startswith('dryrun_') -%}
    {% do run_query("drop schema " ~ target.database ~ "." ~ adapter.quote(s) ~ " cascade") %}
    {{ log("Đã xóa schema " ~ s, info=True) }}
  {%- endfor -%}
{% endmacro %}
