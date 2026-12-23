{{ config(alias='bqlkktbc__report_row', post_hook="{{ reconcile(source('src_ioc__bqlkktbc', 'report_row'), ['id']) }}") }}
{{ select_except(source('src_ioc__bqlkktbc', 'report_row'), []) }}
