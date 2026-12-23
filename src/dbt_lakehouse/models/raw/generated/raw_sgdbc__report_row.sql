{{ config(alias='sgdbc__report_row', post_hook="{{ reconcile(source('src_ioc__sgdbc', 'report_row'), ['id']) }}") }}
{{ select_except(source('src_ioc__sgdbc', 'report_row'), []) }}
