{{ config(alias='snnmt__report_cell_change', post_hook="{{ reconcile(source('src_ioc__snnmt', 'report_cell_change'), ['id']) }}") }}
{{ select_except(source('src_ioc__snnmt', 'report_cell_change'), []) }}
