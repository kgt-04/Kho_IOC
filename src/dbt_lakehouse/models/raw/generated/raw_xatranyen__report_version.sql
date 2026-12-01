{{ config(alias='xatranyen__report_version', post_hook="{{ reconcile(source('src_ioc__xatranyen', 'report_version'), ['id']) }}") }}
{{ select_except(source('src_ioc__xatranyen', 'report_version'), ['snapshot']) }}
