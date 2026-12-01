{{ config(alias='public__report_form', post_hook="{{ reconcile(source('src_ioc__public', 'report_form'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'report_form'), []) }}
