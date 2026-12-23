{{ config(alias='catbc__report_form', post_hook="{{ reconcile(source('src_ioc__catbc', 'report_form'), ['id']) }}") }}
{{ select_except(source('src_ioc__catbc', 'report_form'), []) }}
