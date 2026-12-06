{#
  Write–Audit–Publish, bước công bố: chép audit_<schema>.<bảng> sang <schema>.<bảng>.
    dbt run-operation publish_marts --args '{models: [mart_dieu_hanh__phan_anh]}'
  Chỉ gọi SAU khi `dbt run` + `dbt test` với --vars '{wap: true}' đạt.
  CREATE OR REPLACE TABLE của Iceberg là một commit: người đọc thấy bản cũ hoặc bản mới, snapshot cũ vẫn giữ.
  Nguyên tử theo TỪNG bảng, không phải cho cả danh sách. Kiểm tra đủ mọi bảng audit trước khi công bố bảng đầu.
#}
{% macro publish_marts(models) %}
  {%- if not execute -%}{{ return('') }}{%- endif -%}
  {%- if var('dryrun', false) -%}{{ exceptions.raise_compiler_error("publish_marts không chạy với dryrun") }}{%- endif -%}
  {%- if models is string or not models -%}{{ exceptions.raise_compiler_error("publish_marts cần models là danh sách, vd {models: [m1, m2]}") }}{%- endif -%}
  {%- set plan = [] -%}
  {%- for m in models -%}
    {%- set found = graph.nodes.values() | selectattr('resource_type', 'equalto', 'model') | selectattr('name', 'equalto', m) | list -%}
    {%- if not found -%}{{ exceptions.raise_compiler_error("publish_marts: không có model " ~ m) }}{%- endif -%}
    {%- set node = found[0] -%}
    {%- set schema = node.schema[6:] if node.schema.startswith('audit_') else node.schema -%}
    {%- if not schema.startswith('mart_') -%}{{ exceptions.raise_compiler_error("publish_marts: " ~ m ~ " không phải model mart") }}{%- endif -%}
    {%- set src = adapter.get_relation(node.database, 'audit_' ~ schema, node.alias) -%}
    {%- if src is none -%}{{ exceptions.raise_compiler_error("publish_marts: chưa có audit_" ~ schema ~ "." ~ node.alias ~ " (chạy dbt run --vars '{wap: true}' trước)") }}{%- endif -%}
    {%- do plan.append((src, node.database, schema, node.alias)) -%}
  {%- endfor -%}
  {%- for src, db, schema, alias in plan -%}
    {%- set dst = db ~ '.' ~ adapter.quote(schema) ~ '.' ~ adapter.quote(alias) -%}
    {% do run_query("create schema if not exists " ~ db ~ "." ~ adapter.quote(schema)) %}
    {% do run_query("create or replace table " ~ dst ~ " as select * from " ~ src) %}
    {%- set n = run_query("select count(*) from " ~ dst).columns[0].values()[0] -%}
    {{ log("PUBLISH " ~ src ~ " -> " ~ dst ~ ": " ~ n ~ " dòng", info=True) }}
  {%- endfor -%}
{% endmacro %}
