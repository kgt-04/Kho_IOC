{{ config(alias='bqlkcnbc__report_sheet', post_hook="{{ reconcile(source('src_ioc__bqlkcnbc', 'report_sheet'), ['id']) }}") }}
{{ select_except(source('src_ioc__bqlkcnbc', 'report_sheet'), []) }}
