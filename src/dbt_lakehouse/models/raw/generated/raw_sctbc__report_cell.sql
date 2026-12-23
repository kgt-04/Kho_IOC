{{ config(alias='sctbc__report_cell', post_hook="{{ reconcile(source('src_ioc__sctbc', 'report_cell'), ['id']) }}") }}
{{ select_except(source('src_ioc__sctbc', 'report_cell'), []) }}
