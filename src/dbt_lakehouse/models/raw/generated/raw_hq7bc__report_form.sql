{{ config(alias='hq7bc__report_form', post_hook="{{ reconcile(source('src_ioc__hq7bc', 'report_form'), ['id']) }}") }}
{{ select_except(source('src_ioc__hq7bc', 'report_form'), []) }}
