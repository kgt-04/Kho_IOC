{{ config(alias='xatranyen__report_form', post_hook="{{ reconcile(source('src_ioc__xatranyen', 'report_form'), ['id']) }}") }}
{{ select_except(source('src_ioc__xatranyen', 'report_form'), []) }}
