{{ config(alias='khcnbc__report_version', post_hook="{{ reconcile(source('src_ioc__khcnbc', 'report_version'), ['id']) }}") }}
{{ select_except(source('src_ioc__khcnbc', 'report_version'), ['snapshot']) }}
