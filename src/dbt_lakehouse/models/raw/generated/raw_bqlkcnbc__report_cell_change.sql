{{ config(alias='bqlkcnbc__report_cell_change', post_hook="{{ reconcile(source('src_ioc__bqlkcnbc', 'report_cell_change'), ['id']) }}") }}
{{ select_except(source('src_ioc__bqlkcnbc', 'report_cell_change'), ['user_name']) }}
