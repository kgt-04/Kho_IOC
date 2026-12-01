{{ config(alias='khcnbc__report_cell', post_hook="{{ reconcile(source('src_ioc__khcnbc', 'report_cell'), ['id']) }}") }}
{{ select_except(source('src_ioc__khcnbc', 'report_cell'), []) }}
