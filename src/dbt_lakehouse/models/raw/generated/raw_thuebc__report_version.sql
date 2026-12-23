{{ config(alias='thuebc__report_version', post_hook="{{ reconcile(source('src_ioc__thuebc', 'report_version'), ['id']) }}") }}
{{ select_except(source('src_ioc__thuebc', 'report_version'), ['snapshot']) }}
