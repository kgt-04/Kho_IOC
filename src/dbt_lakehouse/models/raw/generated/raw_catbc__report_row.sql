{{ config(alias='catbc__report_row', post_hook="{{ reconcile(source('src_ioc__catbc', 'report_row'), ['id']) }}") }}
{{ select_except(source('src_ioc__catbc', 'report_row'), []) }}
