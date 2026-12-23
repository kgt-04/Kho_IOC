{{ config(alias='tttbc__report_cell', post_hook="{{ reconcile(source('src_ioc__tttbc', 'report_cell'), ['id']) }}") }}
{{ select_except(source('src_ioc__tttbc', 'report_cell'), []) }}
