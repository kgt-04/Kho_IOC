-- Cách nạp: incremental_watermark (khóa id, mốc updated_at_utc)
{{ config(alias='public__report_version', enabled=not (var('cdc_enabled', false) and 'report_version' in var('cdc_tables', [])), materialized='incremental', incremental_strategy='merge', unique_key='id',
    on_schema_change='append_new_columns', views_enabled=false,
    full_refresh=(true if var('full_refresh', false) else none),
    post_hook=["{{ raw_delete_missing_keys(source('src_ioc__public', 'report_version'), 'id') }}", "{{ reconcile_incremental(source('src_ioc__public', 'report_version'), 'id', 'updated_at_utc') }}"]) }}
{{ select_except(source('src_ioc__public', 'report_version'), ['snapshot']) }}
{{ raw_delta_filter(source('src_ioc__public', 'report_version'), 'id', 'updated_at_utc', 'watermark') }}
