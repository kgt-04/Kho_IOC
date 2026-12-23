{{ config(alias='phuonglaocai__report_static', post_hook="{{ reconcile(source('src_ioc__phuonglaocai', 'report_static'), ['key']) }}") }}
{{ select_except(source('src_ioc__phuonglaocai', 'report_static'), []) }}
