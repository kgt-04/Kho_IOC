{{ config(alias='thuebc__report_form', post_hook="{{ reconcile(source('src_ioc__thuebc', 'report_form'), ['id']) }}") }}
{{ select_except(source('src_ioc__thuebc', 'report_form'), []) }}
