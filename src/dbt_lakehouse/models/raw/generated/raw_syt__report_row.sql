{{ config(alias='syt__report_row', post_hook="{{ reconcile(source('src_ioc__syt', 'report_row'), ['id']) }}") }}
{{ select_except(source('src_ioc__syt', 'report_row'), []) }}
