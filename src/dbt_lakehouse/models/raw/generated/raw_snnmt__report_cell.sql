{{ config(alias='snnmt__report_cell', post_hook="{{ reconcile(source('src_ioc__snnmt', 'report_cell'), ['id']) }}") }}
{{ select_except(source('src_ioc__snnmt', 'report_cell'), []) }}
