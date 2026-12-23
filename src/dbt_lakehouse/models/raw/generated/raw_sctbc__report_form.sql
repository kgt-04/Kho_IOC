{{ config(alias='sctbc__report_form', post_hook="{{ reconcile(source('src_ioc__sctbc', 'report_form'), ['id']) }}") }}
{{ select_except(source('src_ioc__sctbc', 'report_form'), []) }}
