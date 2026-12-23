{{ config(alias='tttbc__report_form', post_hook="{{ reconcile(source('src_ioc__tttbc', 'report_form'), ['id']) }}") }}
{{ select_except(source('src_ioc__tttbc', 'report_form'), []) }}
