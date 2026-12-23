{{ config(alias='sctbc__report_version', post_hook="{{ reconcile(source('src_ioc__sctbc', 'report_version'), ['id']) }}") }}
{{ select_except(source('src_ioc__sctbc', 'report_version'), ['snapshot']) }}
