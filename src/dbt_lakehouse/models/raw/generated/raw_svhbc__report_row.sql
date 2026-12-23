{{ config(alias='svhbc__report_row', post_hook="{{ reconcile(source('src_ioc__svhbc', 'report_row'), ['id']) }}") }}
{{ select_except(source('src_ioc__svhbc', 'report_row'), []) }}
