{{ config(alias='sngvbc__report_sheet', post_hook="{{ reconcile(source('src_ioc__sngvbc', 'report_sheet'), ['id']) }}") }}
{{ select_except(source('src_ioc__sngvbc', 'report_sheet'), []) }}
