{{ config(alias='bqlkcnbc__report_row', post_hook="{{ reconcile(source('src_ioc__bqlkcnbc', 'report_row'), ['id']) }}") }}
{{ select_except(source('src_ioc__bqlkcnbc', 'report_row'), []) }}
