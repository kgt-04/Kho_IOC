{{ config(alias='svhbc__report_cell', post_hook="{{ reconcile(source('src_ioc__svhbc', 'report_cell'), ['id']) }}") }}
{{ select_except(source('src_ioc__svhbc', 'report_cell'), []) }}
