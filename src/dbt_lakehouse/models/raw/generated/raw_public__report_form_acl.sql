{{ config(alias='public__report_form_acl', post_hook="{{ reconcile(source('src_ioc__public', 'report_form_acl'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'report_form_acl'), []) }}
