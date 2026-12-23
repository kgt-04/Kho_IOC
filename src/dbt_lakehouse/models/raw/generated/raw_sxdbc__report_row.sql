{{ config(alias='sxdbc__report_row', post_hook="{{ reconcile(source('src_ioc__sxdbc', 'report_row'), ['id']) }}") }}
{{ select_except(source('src_ioc__sxdbc', 'report_row'), []) }}
