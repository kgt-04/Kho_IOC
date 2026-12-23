{{ config(alias='bqlkktbc__report_static', post_hook="{{ reconcile(source('src_ioc__bqlkktbc', 'report_static'), ['key']) }}") }}
{{ select_except(source('src_ioc__bqlkktbc', 'report_static'), []) }}
