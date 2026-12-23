{{ config(alias='public__report_form_phien_ban', enabled=not (var('cdc_enabled', false) and 'report_form_phien_ban' in var('cdc_tables', [])), post_hook="{{ reconcile(source('src_ioc__public', 'report_form_phien_ban'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'report_form_phien_ban'), []) }}
