{{ config(alias='bqlkcnbc__report_static', post_hook="{{ reconcile(source('src_ioc__bqlkcnbc', 'report_static'), ['key']) }}") }}
{{ select_except(source('src_ioc__bqlkcnbc', 'report_static'), []) }}
