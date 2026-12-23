{{ config(alias='sgdbc__report_cell', post_hook="{{ reconcile(source('src_ioc__sgdbc', 'report_cell'), ['id']) }}") }}
{{ select_except(source('src_ioc__sgdbc', 'report_cell'), []) }}
