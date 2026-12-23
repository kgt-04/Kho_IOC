{{ config(alias='bqlkktbc__report_version', post_hook="{{ reconcile(source('src_ioc__bqlkktbc', 'report_version'), ['id']) }}") }}
{{ select_except(source('src_ioc__bqlkktbc', 'report_version'), ['snapshot']) }}
