{{ config(alias='bqlkcnbc__report_form', post_hook="{{ reconcile(source('src_ioc__bqlkcnbc', 'report_form'), ['id']) }}") }}
{{ select_except(source('src_ioc__bqlkcnbc', 'report_form'), []) }}
