{{ config(alias='catbc__report_cell', post_hook="{{ reconcile(source('src_ioc__catbc', 'report_cell'), ['id']) }}") }}
{{ select_except(source('src_ioc__catbc', 'report_cell'), []) }}
