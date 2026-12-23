{{ config(alias='snvbc__report_sheet', post_hook="{{ reconcile(source('src_ioc__snvbc', 'report_sheet'), ['id']) }}") }}
{{ select_except(source('src_ioc__snvbc', 'report_sheet'), []) }}
