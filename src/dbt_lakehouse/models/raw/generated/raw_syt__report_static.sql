{{ config(alias='syt__report_static', post_hook="{{ reconcile(source('src_ioc__syt', 'report_static'), ['key']) }}") }}
{{ select_except(source('src_ioc__syt', 'report_static'), []) }}
