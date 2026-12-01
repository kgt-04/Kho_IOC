{{ config(alias='xatranyen__report_sheet', post_hook="{{ reconcile(source('src_ioc__xatranyen', 'report_sheet'), ['id']) }}") }}
{{ select_except(source('src_ioc__xatranyen', 'report_sheet'), []) }}
