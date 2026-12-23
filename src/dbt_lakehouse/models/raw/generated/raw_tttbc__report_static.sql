{{ config(alias='tttbc__report_static', post_hook="{{ reconcile(source('src_ioc__tttbc', 'report_static'), ['key']) }}") }}
{{ select_except(source('src_ioc__tttbc', 'report_static'), []) }}
