{{ config(alias='hq7bc__report_version', post_hook="{{ reconcile(source('src_ioc__hq7bc', 'report_version'), ['id']) }}") }}
{{ select_except(source('src_ioc__hq7bc', 'report_version'), ['snapshot']) }}
