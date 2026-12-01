{{ config(alias='xatranyen__report_cell', post_hook="{{ reconcile(source('src_ioc__xatranyen', 'report_cell'), ['id']) }}") }}
{{ select_except(source('src_ioc__xatranyen', 'report_cell'), []) }}
