{{ config(alias='snvbc__report_version', post_hook="{{ reconcile(source('src_ioc__snvbc', 'report_version'), ['id']) }}") }}
{{ select_except(source('src_ioc__snvbc', 'report_version'), ['snapshot']) }}
