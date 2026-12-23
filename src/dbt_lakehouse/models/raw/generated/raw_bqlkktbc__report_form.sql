{{ config(alias='bqlkktbc__report_form', post_hook="{{ reconcile(source('src_ioc__bqlkktbc', 'report_form'), ['id']) }}") }}
{{ select_except(source('src_ioc__bqlkktbc', 'report_form'), []) }}
