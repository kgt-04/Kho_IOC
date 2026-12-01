{{ config(alias='phuonglaocai__report_cell', post_hook="{{ reconcile(source('src_ioc__phuonglaocai', 'report_cell'), ['id']) }}") }}
{{ select_except(source('src_ioc__phuonglaocai', 'report_cell'), []) }}
