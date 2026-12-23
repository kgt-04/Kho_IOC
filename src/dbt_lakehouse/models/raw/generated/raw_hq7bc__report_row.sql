{{ config(alias='hq7bc__report_row', post_hook="{{ reconcile(source('src_ioc__hq7bc', 'report_row'), ['id']) }}") }}
{{ select_except(source('src_ioc__hq7bc', 'report_row'), []) }}
