{{ config(alias='svhbc__report_static', post_hook="{{ reconcile(source('src_ioc__svhbc', 'report_static'), ['key']) }}") }}
{{ select_except(source('src_ioc__svhbc', 'report_static'), []) }}
