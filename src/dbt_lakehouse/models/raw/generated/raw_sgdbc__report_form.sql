{{ config(alias='sgdbc__report_form', post_hook="{{ reconcile(source('src_ioc__sgdbc', 'report_form'), ['id']) }}") }}
{{ select_except(source('src_ioc__sgdbc', 'report_form'), []) }}
