{{ config(alias='stpbc__report_cell', post_hook="{{ reconcile(source('src_ioc__stpbc', 'report_cell'), ['id']) }}") }}
{{ select_except(source('src_ioc__stpbc', 'report_cell'), []) }}
