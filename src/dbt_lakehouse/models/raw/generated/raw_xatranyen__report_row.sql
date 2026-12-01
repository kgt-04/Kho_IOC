{{ config(alias='xatranyen__report_row', post_hook="{{ reconcile(source('src_ioc__xatranyen', 'report_row'), ['id']) }}") }}
{{ select_except(source('src_ioc__xatranyen', 'report_row'), []) }}
