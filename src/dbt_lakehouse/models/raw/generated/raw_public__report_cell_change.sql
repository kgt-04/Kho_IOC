-- Cách nạp: append (khóa id, mốc at_utc)
{{ config(alias='public__report_cell_change', enabled=not (var('cdc_enabled', false) and 'report_cell_change' in var('cdc_tables', [])), materialized='incremental', incremental_strategy='append', unique_key='id',
    on_schema_change='append_new_columns', views_enabled=false,
    full_refresh=(true if var('full_refresh', false) else none),
    post_hook=["{{ reconcile_incremental(source('src_ioc__public', 'report_cell_change'), 'id', 'at_utc') }}"]) }}
{{ select_except(source('src_ioc__public', 'report_cell_change'), []) }}
{{ raw_delta_filter(source('src_ioc__public', 'report_cell_change'), 'id', 'at_utc', 'append') }}
