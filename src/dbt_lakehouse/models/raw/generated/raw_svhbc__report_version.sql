{{ config(alias='svhbc__report_version', post_hook="{{ reconcile(source('src_ioc__svhbc', 'report_version'), ['id']) }}") }}
{{ select_except(source('src_ioc__svhbc', 'report_version'), ['snapshot']) }}
