{{ config(alias='sdttgbc__report_form', post_hook="{{ reconcile(source('src_ioc__sdttgbc', 'report_form'), ['id']) }}") }}
{{ select_except(source('src_ioc__sdttgbc', 'report_form'), []) }}
