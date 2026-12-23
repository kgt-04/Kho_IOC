{{ config(alias='hq7bc__report_sheet', post_hook="{{ reconcile(source('src_ioc__hq7bc', 'report_sheet'), ['id']) }}") }}
{{ select_except(source('src_ioc__hq7bc', 'report_sheet'), []) }}
