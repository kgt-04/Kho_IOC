{{ config(alias='stpbc__report_sheet', post_hook="{{ reconcile(source('src_ioc__stpbc', 'report_sheet'), ['id']) }}") }}
{{ select_except(source('src_ioc__stpbc', 'report_sheet'), []) }}
