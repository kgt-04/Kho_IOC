{{ config(alias='sxdbc__report_form', post_hook="{{ reconcile(source('src_ioc__sxdbc', 'report_form'), ['id']) }}") }}
{{ select_except(source('src_ioc__sxdbc', 'report_form'), []) }}
