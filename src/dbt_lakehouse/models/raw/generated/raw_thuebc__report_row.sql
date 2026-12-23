{{ config(alias='thuebc__report_row', post_hook="{{ reconcile(source('src_ioc__thuebc', 'report_row'), ['id']) }}") }}
{{ select_except(source('src_ioc__thuebc', 'report_row'), []) }}
