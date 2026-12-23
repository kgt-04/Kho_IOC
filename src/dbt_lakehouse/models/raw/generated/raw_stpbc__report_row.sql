{{ config(alias='stpbc__report_row', post_hook="{{ reconcile(source('src_ioc__stpbc', 'report_row'), ['id']) }}") }}
{{ select_except(source('src_ioc__stpbc', 'report_row'), []) }}
