{{ config(alias='snvbc__report_static', post_hook="{{ reconcile(source('src_ioc__snvbc', 'report_static'), ['key']) }}") }}
{{ select_except(source('src_ioc__snvbc', 'report_static'), []) }}
