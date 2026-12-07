{{ config(alias='public__report_row', enabled=not (var('cdc_enabled', false) and 'report_row' in var('cdc_tables', [])), post_hook="{{ reconcile(source('src_ioc__public', 'report_row'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'report_row'), []) }}
