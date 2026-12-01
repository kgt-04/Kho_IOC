{# Tạo foreign table (postgres_fdw -> ioc_laocai) cho mọi source `src_<schema>` khai báo trong
   models/raw/_sources.yml. Nguồn duy nhất cho danh sách bảng = sources.yml.
   - meta.import_all: true  -> nhập cả schema (các schema biểu phẳng ioc_*_bieu)
   - ngược lại              -> chỉ LIMIT TO các bảng khai báo
   Chạy: dbt run-operation import_foreign_schemas #}
{% macro import_foreign_schemas() %}
  {% set by_source = {} %}
  {% for node in graph.sources.values() %}
    {% if node.source_name.startswith('src_') %}
      {% set _ = by_source.setdefault(node.source_name, {'import_all': node.source_meta.get('import_all', false), 'tables': []}) %}
      {% do by_source[node.source_name]['tables'].append(node.identifier) %}
    {% endif %}
  {% endfor %}

  {% for src, cfg in by_source.items() %}
    {% set remote = src[4:] %}
    {% do run_query('drop schema if exists ' ~ src ~ ' cascade') %}
    {% do run_query('create schema ' ~ src) %}
    {% if cfg['import_all'] %}
      {% do run_query('import foreign schema ' ~ remote ~ ' from server ioc_src into ' ~ src) %}
    {% else %}
      {% set tbls = [] %}
      {% for t in cfg['tables'] %}{% do tbls.append('"' ~ t ~ '"') %}{% endfor %}
      {% do run_query('import foreign schema ' ~ remote ~ ' limit to (' ~ tbls | join(', ') ~ ') from server ioc_src into ' ~ src) %}
    {% endif %}
    {{ log('Đã nhập foreign schema ' ~ src ~ ' (' ~ (cfg['tables'] | length) ~ ' bảng khai báo)', info=True) }}
  {% endfor %}
  {% do run_query('commit') %}
{% endmacro %}
