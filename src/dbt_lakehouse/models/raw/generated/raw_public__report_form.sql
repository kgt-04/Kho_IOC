{{ config(alias='public__report_form', enabled=not (var('cdc_enabled', false) and 'report_form' in var('cdc_tables', [])), post_hook="{{ reconcile(source('src_ioc__public', 'report_form'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'report_form'), []) }}
