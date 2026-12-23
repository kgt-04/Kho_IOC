{{ config(alias='public__report_workflow', enabled=not (var('cdc_enabled', false) and 'report_workflow' in var('cdc_tables', [])), post_hook="{{ reconcile(source('src_ioc__public', 'report_workflow'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'report_workflow'), []) }}
