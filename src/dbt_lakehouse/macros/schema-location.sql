{# Bố cục S3: schema thuộc tầng mart/quality/tmp được tạo kèm location s3://lakehouse/warehouse/<tầng>/<schema>/ (Trino không đổi
   được vị trí sau khi tạo). Phải khớp src/data_loader/lakehouse_layout.py. Schema khác (raw, silver, dwh...) dùng vị trí mặc định. #}
{% macro schema_location_clause(schema) -%}
  {%- set s = schema | lower -%}
  {%- if s.startswith('audit_') or s.startswith('dryrun_') or s == 'dbt_test__audit' -%}{%- set tang = 'tmp' -%}
  {%- elif s.startswith('mart_') -%}{%- set tang = 'mart' -%}
  {%- elif s in ['dq', 'gov'] -%}{%- set tang = 'quality' -%}
  {%- else -%}{%- set tang = none -%}{%- endif -%}
  {%- if tang -%}with (location = 's3://lakehouse/warehouse/{{ tang }}/{{ s }}/'){%- endif -%}
{%- endmacro %}

{# Ghi đè macro tạo schema của dbt-trino để mọi schema do dbt tạo (mart_*, audit_*, dq, dbt_test__audit) đúng tầng. #}
{% macro trino__create_schema(relation) -%}
  {%- call statement('create_schema') -%}
    create schema if not exists {{ relation.without_identifier() }} {{ schema_location_clause(relation.schema) }}
  {%- endcall -%}
{% endmacro %}