{{ config(alias='khcnbc__report_row', post_hook="{{ reconcile(source('src_ioc__khcnbc', 'report_row'), ['id']) }}") }}
{{ select_except(source('src_ioc__khcnbc', 'report_row'), []) }}
