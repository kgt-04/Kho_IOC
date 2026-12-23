{{ config(alias='snvbc__report_row', post_hook="{{ reconcile(source('src_ioc__snvbc', 'report_row'), ['id']) }}") }}
{{ select_except(source('src_ioc__snvbc', 'report_row'), []) }}
