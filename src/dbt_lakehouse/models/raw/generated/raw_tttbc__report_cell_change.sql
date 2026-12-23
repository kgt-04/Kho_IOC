{{ config(alias='tttbc__report_cell_change', post_hook="{{ reconcile(source('src_ioc__tttbc', 'report_cell_change'), ['id']) }}") }}
{{ select_except(source('src_ioc__tttbc', 'report_cell_change'), ['user_name']) }}
