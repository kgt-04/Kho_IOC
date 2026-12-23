{{ config(alias='public__report_workflow_assignment', enabled=not (var('cdc_enabled', false) and 'report_workflow_assignment' in var('cdc_tables', [])), post_hook="{{ reconcile(source('src_ioc__public', 'report_workflow_assignment'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'report_workflow_assignment'), []) }}
