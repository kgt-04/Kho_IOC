{{ config(alias='snnmt__report_static', post_hook="{{ reconcile(source('src_ioc__snnmt', 'report_static'), ['key']) }}") }}
{{ select_except(source('src_ioc__snnmt', 'report_static'), []) }}
