{{ config(alias='bqlkktbc__report_cell', post_hook="{{ reconcile(source('src_ioc__bqlkktbc', 'report_cell'), ['id']) }}") }}
{{ select_except(source('src_ioc__bqlkktbc', 'report_cell'), []) }}
