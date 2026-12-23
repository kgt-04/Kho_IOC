{{ config(alias='sdttgbc__report_static', post_hook="{{ reconcile(source('src_ioc__sdttgbc', 'report_static'), ['key']) }}") }}
{{ select_except(source('src_ioc__sdttgbc', 'report_static'), []) }}
