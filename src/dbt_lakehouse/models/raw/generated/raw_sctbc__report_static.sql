{{ config(alias='sctbc__report_static', post_hook="{{ reconcile(source('src_ioc__sctbc', 'report_static'), ['key']) }}") }}
{{ select_except(source('src_ioc__sctbc', 'report_static'), []) }}
