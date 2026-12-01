{#
  Dựng trạng thái HIỆN TẠI của 1 bảng nguồn từ changelog CDC (pha 09).
  Dùng trong model incremental (merge theo khóa) + post_hook xóa dòng có sự kiện cuối là delete:
    {{ config(materialized='incremental', incremental_strategy='merge', unique_key='id',
              on_schema_change='append_new_columns', post_hook="delete from {{ this }} where _op = 'd'") }}
    {{ cdc_current_state('report_form') }}

  - Sự kiện cuối mỗi khóa: thứ tự _lsn (theo khóa, LSN tăng đúng thứ tự commit nhờ khóa dòng), hòa thì _kafka_offset.
    Sự kiện lặp (Debezium phát lại sau restart, cùng LSN) bị gộp -> không trùng.
  - Incremental: chỉ đọc sự kiện có _ts_ms >= mốc lớn nhất đã nạp (bao gồm hòa) -> chạy lại không đổi kết quả.
  - Kiểu cột lấy theo bảng nguồn (catalog var cdc_source_catalog, mặc định src_cdc_sandbox qua gateway),
    giải mã kiểu Debezium: MicroTimestamp (bigint micro giây), Date (int ngày), ZonedTimestamp (chuỗi ISO), Json (chuỗi).
  - Cột mới ở nguồn chỉ xuất hiện khi changelog đã có cột đó (sink tự tiến hóa schema khi có sự kiện mang cột mới).
#}
{% macro cdc_current_state(table, key=['id'], src_schema='public') %}
  {%- set changelog = source('cdc_changelog', 'cdc_' ~ src_schema ~ '__' ~ table) -%}
  {%- set src_rel = api.Relation.create(database=var('cdc_source_catalog', 'src_cdc_sandbox'),
                                        schema=src_schema, identifier=table) -%}
  {%- set log_types = {} -%}
  {%- set src_cols = [] -%}
  {%- if execute -%}
    {%- for c in adapter.get_columns_in_relation(changelog) %}{% do log_types.update({c.name | lower: c.dtype | lower}) %}{% endfor -%}
    {%- for c in adapter.get_columns_in_relation(src_rel) if (c.name | lower) in log_types %}{% do src_cols.append(c) %}{% endfor -%}
  {%- endif %}
with ev as (
    select *,
           row_number() over (partition by {{ key | join(', ') }} order by _lsn desc, _kafka_offset desc) as _rn
    from {{ changelog }}
    {%- if is_incremental() %}
    where _ts_ms >= (select coalesce(to_unixtime(max(_loaded_at)) * 1000, 0) from {{ this }})
    {%- endif %}
)
select
{%- for c in src_cols %}
  {#- Sự kiện delete (REPLICA IDENTITY DEFAULT) chỉ mang khóa; cột khác Debezium điền giá trị mặc định ("" / 0) -> bỏ #}
  {%- if (c.name | lower) in key %}
    {{ cdc_decode_column(c, log_types[c.name | lower]) }} as {{ adapter.quote(c.name | lower) }},
  {%- else %}
    case when _op <> 'd' then {{ cdc_decode_column(c, log_types[c.name | lower]) }} end as {{ adapter.quote(c.name | lower) }},
  {%- endif %}
{%- endfor %}
    case _op when 'r' then 'snapshot' else _op end as _op,
    cast(from_unixtime_nanos(_ts_ms * 1000000) as timestamp(6) with time zone) as _loaded_at,
    '{{ invocation_id }}' as _run_id
from ev
where _rn = 1
{% endmacro %}

{# Đối chiếu nguồn CDC <-> trạng thái hiện tại cho mọi bảng CDC trong 1 lần gọi (ghi gov.recon_result):
   dbt run-operation cdc_recon_all  [--args '{src_catalog: src_cdc_sandbox}'] #}
{% macro cdc_recon_all(tables=['report_form', 'report_sheet', 'report_row', 'report_cell'], src_schema='public',
                       src_catalog=none) %}
  {%- set cat = src_catalog or var('cdc_source_catalog', 'src_cdc_sandbox') -%}
  {%- for t in tables %}
    {% do recon_adhoc(cat ~ '.' ~ src_schema ~ '.' ~ t,
                      target.database ~ '.raw.cdc_state_' ~ src_schema ~ '__' ~ t, ['id'], 'raw_cdc') %}
  {%- endfor %}
{% endmacro %}

{# Giải mã 1 cột changelog (kiểu Debezium/Connect) về đúng kiểu Trino của cột nguồn #}
{% macro cdc_decode_column(src_col, log_type) -%}
  {%- set q = adapter.quote(src_col.name | lower) -%}
  {%- set dt = src_col.data_type | lower -%}  {#- data_type giữ (p,s); dtype bỏ mất -#}
  {%- set is_num = log_type in ['bigint', 'integer'] -%}
  {%- if dt.startswith('timestamp') and 'with time zone' in dt and not is_num -%}
    cast(from_iso8601_timestamp({{ q }}) as {{ dt }})
  {%- elif dt.startswith('timestamp') and is_num -%}
    {#- Debezium adaptive: timestamp(0..3) -> mili giây, timestamp(4..6) -> micro giây (giờ "tường" coi như UTC) #}
    {%- set to_nanos = '1000000' if dt in ['timestamp(0)', 'timestamp(1)', 'timestamp(2)', 'timestamp(3)'] else '1000' -%}
    cast(from_unixtime_nanos({{ q }} * {{ to_nanos }}) at time zone 'UTC' as {{ dt }})
  {%- elif dt == 'date' and is_num -%}
    date_add('day', {{ q }}, date '1970-01-01')
  {%- elif dt == 'json' -%}
    json_parse({{ q }})
  {%- else -%}
    cast({{ q }} as {{ dt }})
  {%- endif -%}
{%- endmacro %}
