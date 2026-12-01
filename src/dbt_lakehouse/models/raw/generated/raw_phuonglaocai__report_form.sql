{{ config(alias='phuonglaocai__report_form', post_hook="{{ reconcile(source('src_ioc__phuonglaocai', 'report_form'), ['id']) }}") }}
{{ select_except(source('src_ioc__phuonglaocai', 'report_form'), []) }}
