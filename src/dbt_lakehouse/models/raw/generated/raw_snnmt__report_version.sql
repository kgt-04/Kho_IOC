{{ config(alias='snnmt__report_version', post_hook="{{ reconcile(source('src_ioc__snnmt', 'report_version'), ['id']) }}") }}
{{ select_except(source('src_ioc__snnmt', 'report_version'), ['snapshot']) }}
