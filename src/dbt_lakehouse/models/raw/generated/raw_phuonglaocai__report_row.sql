{{ config(alias='phuonglaocai__report_row', post_hook="{{ reconcile(source('src_ioc__phuonglaocai', 'report_row'), ['id']) }}") }}
{{ select_except(source('src_ioc__phuonglaocai', 'report_row'), []) }}
