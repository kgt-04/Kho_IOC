{{ config(alias='public__report_bc_flow', enabled=not (var('cdc_enabled', false) and 'report_bc_flow' in var('cdc_tables', [])), post_hook="{{ reconcile(source('src_ioc__public', 'report_bc_flow'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'report_bc_flow'), []) }}
