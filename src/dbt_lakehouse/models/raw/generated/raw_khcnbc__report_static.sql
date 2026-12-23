{{ config(alias='khcnbc__report_static', post_hook="{{ reconcile(source('src_ioc__khcnbc', 'report_static'), ['key']) }}") }}
{{ select_except(source('src_ioc__khcnbc', 'report_static'), []) }}
