{{ config(alias='sngvbc__report_row', post_hook="{{ reconcile(source('src_ioc__sngvbc', 'report_row'), ['id']) }}") }}
{{ select_except(source('src_ioc__sngvbc', 'report_row'), []) }}
