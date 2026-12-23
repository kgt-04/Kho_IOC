{{ config(alias='bqlkcnbc__report_cell', post_hook="{{ reconcile(source('src_ioc__bqlkcnbc', 'report_cell'), ['id']) }}") }}
{{ select_except(source('src_ioc__bqlkcnbc', 'report_cell'), []) }}
