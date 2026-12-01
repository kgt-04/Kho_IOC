{{ config(alias='phuonglaocai__report_version', post_hook="{{ reconcile(source('src_ioc__phuonglaocai', 'report_version'), ['id']) }}") }}
{{ select_except(source('src_ioc__phuonglaocai', 'report_version'), ['snapshot']) }}
