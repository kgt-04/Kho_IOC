{{ config(alias='snvbc__report_form', post_hook="{{ reconcile(source('src_ioc__snvbc', 'report_form'), ['id']) }}") }}
{{ select_except(source('src_ioc__snvbc', 'report_form'), []) }}
