{{ config(alias='sngvbc__report_version', post_hook="{{ reconcile(source('src_ioc__sngvbc', 'report_version'), ['id']) }}") }}
{{ select_except(source('src_ioc__sngvbc', 'report_version'), ['snapshot']) }}
