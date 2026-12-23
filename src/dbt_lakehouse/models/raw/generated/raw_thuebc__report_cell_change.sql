{{ config(alias='thuebc__report_cell_change', post_hook="{{ reconcile(source('src_ioc__thuebc', 'report_cell_change'), ['id']) }}") }}
{{ select_except(source('src_ioc__thuebc', 'report_cell_change'), ['user_name']) }}
