{{ config(alias='phuonglaocai__report_sheet', post_hook="{{ reconcile(source('src_ioc__phuonglaocai', 'report_sheet'), ['id']) }}") }}
{{ select_except(source('src_ioc__phuonglaocai', 'report_sheet'), []) }}
