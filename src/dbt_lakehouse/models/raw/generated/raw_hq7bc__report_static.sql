{{ config(alias='hq7bc__report_static', post_hook="{{ reconcile(source('src_ioc__hq7bc', 'report_static'), ['key']) }}") }}
{{ select_except(source('src_ioc__hq7bc', 'report_static'), []) }}
