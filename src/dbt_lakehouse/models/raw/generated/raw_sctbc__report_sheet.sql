{{ config(alias='sctbc__report_sheet', post_hook="{{ reconcile(source('src_ioc__sctbc', 'report_sheet'), ['id']) }}") }}
{{ select_except(source('src_ioc__sctbc', 'report_sheet'), []) }}
