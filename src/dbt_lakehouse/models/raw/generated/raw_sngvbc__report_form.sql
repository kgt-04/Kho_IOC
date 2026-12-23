{{ config(alias='sngvbc__report_form', post_hook="{{ reconcile(source('src_ioc__sngvbc', 'report_form'), ['id']) }}") }}
{{ select_except(source('src_ioc__sngvbc', 'report_form'), []) }}
