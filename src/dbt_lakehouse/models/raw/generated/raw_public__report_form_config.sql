{{ config(alias='public__report_form_config', enabled=not (var('cdc_enabled', false) and 'report_form_config' in var('cdc_tables', [])), post_hook="{{ reconcile(source('src_ioc__public', 'report_form_config'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'report_form_config'), []) }}
