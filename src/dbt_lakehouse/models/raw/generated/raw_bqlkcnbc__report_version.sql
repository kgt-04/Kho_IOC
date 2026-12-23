{{ config(alias='bqlkcnbc__report_version', post_hook="{{ reconcile(source('src_ioc__bqlkcnbc', 'report_version'), ['id']) }}") }}
{{ select_except(source('src_ioc__bqlkcnbc', 'report_version'), ['snapshot']) }}
