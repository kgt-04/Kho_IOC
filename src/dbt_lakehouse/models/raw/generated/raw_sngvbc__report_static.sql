{{ config(alias='sngvbc__report_static', post_hook="{{ reconcile(source('src_ioc__sngvbc', 'report_static'), ['key']) }}") }}
{{ select_except(source('src_ioc__sngvbc', 'report_static'), []) }}
