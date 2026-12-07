{{ config(alias='public__report_cell', enabled=not (var('cdc_enabled', false) and 'report_cell' in var('cdc_tables', [])), post_hook="{{ reconcile(source('src_ioc__public', 'report_cell'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'report_cell'), []) }}
