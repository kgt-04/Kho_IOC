{{ config(alias='snnmt__report_row', post_hook="{{ reconcile(source('src_ioc__snnmt', 'report_row'), ['id']) }}") }}
{{ select_except(source('src_ioc__snnmt', 'report_row'), []) }}
