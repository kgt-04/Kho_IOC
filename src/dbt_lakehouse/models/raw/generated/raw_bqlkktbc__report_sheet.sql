{{ config(alias='bqlkktbc__report_sheet', post_hook="{{ reconcile(source('src_ioc__bqlkktbc', 'report_sheet'), ['id']) }}") }}
{{ select_except(source('src_ioc__bqlkktbc', 'report_sheet'), []) }}
