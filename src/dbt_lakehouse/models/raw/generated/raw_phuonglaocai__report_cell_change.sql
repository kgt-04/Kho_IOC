{{ config(alias='phuonglaocai__report_cell_change', post_hook="{{ reconcile(source('src_ioc__phuonglaocai', 'report_cell_change'), ['id']) }}") }}
{{ select_except(source('src_ioc__phuonglaocai', 'report_cell_change'), []) }}
