{{ config(alias='thuebc__report_cell', post_hook="{{ reconcile(source('src_ioc__thuebc', 'report_cell'), ['id']) }}") }}
{{ select_except(source('src_ioc__thuebc', 'report_cell'), []) }}
