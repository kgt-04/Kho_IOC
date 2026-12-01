{{ config(alias='snnmt__report_form', post_hook="{{ reconcile(source('src_ioc__snnmt', 'report_form'), ['id']) }}") }}
{{ select_except(source('src_ioc__snnmt', 'report_form'), []) }}
