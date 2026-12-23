{{ config(alias='thuebc__report_sheet', post_hook="{{ reconcile(source('src_ioc__thuebc', 'report_sheet'), ['id']) }}") }}
{{ select_except(source('src_ioc__thuebc', 'report_sheet'), []) }}
