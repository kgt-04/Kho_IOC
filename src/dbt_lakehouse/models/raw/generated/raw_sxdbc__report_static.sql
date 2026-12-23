{{ config(alias='sxdbc__report_static', post_hook="{{ reconcile(source('src_ioc__sxdbc', 'report_static'), ['key']) }}") }}
{{ select_except(source('src_ioc__sxdbc', 'report_static'), []) }}
