{{ config(alias='sxdbc__report_version', post_hook="{{ reconcile(source('src_ioc__sxdbc', 'report_version'), ['id']) }}") }}
{{ select_except(source('src_ioc__sxdbc', 'report_version'), ['snapshot']) }}
