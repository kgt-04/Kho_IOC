{{ config(alias='sdttgbc__report_sheet', post_hook="{{ reconcile(source('src_ioc__sdttgbc', 'report_sheet'), ['id']) }}") }}
{{ select_except(source('src_ioc__sdttgbc', 'report_sheet'), []) }}
