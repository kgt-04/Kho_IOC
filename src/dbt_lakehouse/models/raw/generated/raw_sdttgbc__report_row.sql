{{ config(alias='sdttgbc__report_row', post_hook="{{ reconcile(source('src_ioc__sdttgbc', 'report_row'), ['id']) }}") }}
{{ select_except(source('src_ioc__sdttgbc', 'report_row'), []) }}
