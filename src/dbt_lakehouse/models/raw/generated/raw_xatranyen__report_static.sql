{{ config(alias='xatranyen__report_static', post_hook="{{ reconcile(source('src_ioc__xatranyen', 'report_static'), ['key']) }}") }}
{{ select_except(source('src_ioc__xatranyen', 'report_static'), []) }}
