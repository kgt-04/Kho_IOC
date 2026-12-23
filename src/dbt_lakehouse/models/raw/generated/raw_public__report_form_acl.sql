{{ config(alias='public__report_form_acl', enabled=not (var('cdc_enabled', false) and 'report_form_acl' in var('cdc_tables', [])), post_hook="{{ reconcile(source('src_ioc__public', 'report_form_acl'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'report_form_acl'), []) }}
