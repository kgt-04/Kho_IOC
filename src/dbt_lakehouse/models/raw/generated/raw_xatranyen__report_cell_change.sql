{{ config(alias='xatranyen__report_cell_change', post_hook="{{ reconcile(source('src_ioc__xatranyen', 'report_cell_change'), ['id']) }}") }}
{{ select_except(source('src_ioc__xatranyen', 'report_cell_change'), []) }}
