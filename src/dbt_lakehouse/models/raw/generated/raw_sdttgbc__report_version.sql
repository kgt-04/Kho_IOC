{{ config(alias='sdttgbc__report_version', post_hook="{{ reconcile(source('src_ioc__sdttgbc', 'report_version'), ['id']) }}") }}
{{ select_except(source('src_ioc__sdttgbc', 'report_version'), ['snapshot']) }}
