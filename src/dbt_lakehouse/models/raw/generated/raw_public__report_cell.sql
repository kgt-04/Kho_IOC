{{ config(alias='public__report_cell', post_hook="{{ reconcile(source('src_ioc__public', 'report_cell'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'report_cell'), []) }}
