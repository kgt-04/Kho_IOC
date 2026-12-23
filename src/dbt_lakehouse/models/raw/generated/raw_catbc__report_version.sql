{{ config(alias='catbc__report_version', post_hook="{{ reconcile(source('src_ioc__catbc', 'report_version'), ['id']) }}") }}
{{ select_except(source('src_ioc__catbc', 'report_version'), ['snapshot']) }}
