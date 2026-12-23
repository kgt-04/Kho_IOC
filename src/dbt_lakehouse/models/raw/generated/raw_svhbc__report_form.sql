{{ config(alias='svhbc__report_form', post_hook="{{ reconcile(source('src_ioc__svhbc', 'report_form'), ['id']) }}") }}
{{ select_except(source('src_ioc__svhbc', 'report_form'), []) }}
