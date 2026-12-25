{# Governance: tạo schema `gov` và các bảng nhật ký (idempotent). Gọi ở on-run-start. #}
{% macro gov_setup() %}
  {% do run_query("create schema if not exists " ~ target.database ~ ".gov " ~ schema_location_clause("gov")) %}
  {% do run_query("
    create table if not exists " ~ target.database ~ ".gov.recon_result (
      run_id varchar, checked_at timestamp(6) with time zone, layer varchar,
      target_table varchar, source_ref varchar,
      src_rows bigint, tgt_rows bigint, src_sig varchar, tgt_sig varchar,
      sample_k bigint, sample_match bigint, status varchar, note varchar)") %}
  {% do run_query("
    create table if not exists " ~ target.database ~ ".gov.run_log (
      run_id varchar, logged_at timestamp(6) with time zone, command varchar,
      node_id varchar, resource_type varchar, status varchar,
      rows_affected bigint, execution_seconds double, message varchar)") %}
  {% do run_query("
    create table if not exists " ~ target.database ~ ".gov.dq_violation (
      violation_id varchar, found_at timestamp(6) with time zone, run_id varchar, source varchar, entity varchar,
      file varchar, sha256 varchar, line_no integer, rule varchar, severity varchar, column_name varchar,
      value varchar, detail varchar, unit_code varchar, unit_name varchar)") %}
{% endmacro %}

{# on-run-end: ghi mọi node của lần chạy vào gov.run_log #}
{% macro log_run_results(results) %}
  {% if execute and results and not var('dryrun', false) %}
    {% set rows = [] %}
    {% for r in results %}
      {% set ra = (r.adapter_response or {}).get('rows_affected') %}
      {% set msg = (r.message or '') | string | replace("'", "''") %}
      {% do rows.append("('" ~ invocation_id ~ "', current_timestamp, '" ~ flags.WHICH ~ "', '"
          ~ r.node.unique_id ~ "', '" ~ r.node.resource_type ~ "', '" ~ r.status ~ "', "
          ~ (ra if ra is not none else 'null') ~ ", " ~ (r.execution_time or 0) ~ ", '" ~ msg[:500] ~ "')") %}
    {% endfor %}
    {% do run_query("insert into " ~ target.database ~ ".gov.run_log values " ~ rows | join(", ")) %}
  {% endif %}
{% endmacro %}
