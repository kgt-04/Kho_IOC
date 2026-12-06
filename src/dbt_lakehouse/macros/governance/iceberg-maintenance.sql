{#
  Bảo trì Iceberg theo chính sách retention (governance): gom file nhỏ + xóa snapshot/file mồ côi cũ.
    dbt run-operation iceberg_maintenance --args '{retention: 7d}'
  - optimize: gom file nhỏ (nhiều lần nạp nhỏ, CDC) thành file lớn
  - expire_snapshots: giữ lịch sử time travel trong `retention` (mặc định 7 ngày, tối thiểu của Trino)
  - remove_orphan_files: dọn file không còn được tham chiếu
  Chỉ bảng thường (không đụng view). Lên lịch hằng đêm bằng Dagster (pha 07).
#}
{% macro iceberg_maintenance(retention='7d', schemas=['raw', 'silver', 'dwh', 'dq', 'gov']) %}
  {%- set db = target.database -%}
  {%- set tables = run_query("select table_schema, table_name from " ~ db ~ ".information_schema.tables "
        ~ "where table_type = 'BASE TABLE' and (table_schema in ('" ~ schemas | join("','") ~ "') "
        ~ "or table_schema like 'mart\\_%' escape '\\' or table_schema like 'audit\\_%' escape '\\') order by 1, 2") -%}
  {%- set ns = namespace(ok=0, err=0) -%}
  {%- for r in tables.rows -%}
    {%- set t = db ~ '."' ~ r[0] ~ '"."' ~ r[1] ~ '"' -%}
    {%- for stmt in ["alter table " ~ t ~ " execute optimize",
                     "alter table " ~ t ~ " execute expire_snapshots(retention_threshold => '" ~ retention ~ "')",
                     "alter table " ~ t ~ " execute remove_orphan_files(retention_threshold => '" ~ retention ~ "')"] -%}
      {%- set res = run_query(stmt) -%}
    {%- endfor -%}
    {%- set ns.ok = ns.ok + 1 -%}
  {%- endfor -%}
  {{ log("Bảo trì Iceberg xong: " ~ ns.ok ~ " bảng, retention " ~ retention, info=True) }}
{% endmacro %}
