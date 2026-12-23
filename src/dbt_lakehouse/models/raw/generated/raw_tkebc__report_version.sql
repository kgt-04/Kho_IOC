{{ config(alias='tkebc__report_version', post_hook="{{ reconcile(source('src_ioc__tkebc', 'report_version'), ['id']) }}") }}
{{ select_except(source('src_ioc__tkebc', 'report_version'), ['snapshot']) }}
