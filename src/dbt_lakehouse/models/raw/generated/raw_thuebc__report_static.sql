{{ config(alias='thuebc__report_static', post_hook="{{ reconcile(source('src_ioc__thuebc', 'report_static'), ['key']) }}") }}
{{ select_except(source('src_ioc__thuebc', 'report_static'), []) }}
