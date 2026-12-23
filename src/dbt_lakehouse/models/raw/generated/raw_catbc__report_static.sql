{{ config(alias='catbc__report_static', post_hook="{{ reconcile(source('src_ioc__catbc', 'report_static'), ['key']) }}") }}
{{ select_except(source('src_ioc__catbc', 'report_static'), []) }}
