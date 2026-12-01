{{ config(alias='syt__report_version', post_hook="{{ reconcile(source('src_ioc__syt', 'report_version'), ['id']) }}") }}
{{ select_except(source('src_ioc__syt', 'report_version'), ['snapshot']) }}
