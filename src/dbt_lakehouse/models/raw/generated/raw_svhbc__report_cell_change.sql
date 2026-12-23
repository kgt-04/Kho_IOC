{{ config(alias='svhbc__report_cell_change', post_hook="{{ reconcile(source('src_ioc__svhbc', 'report_cell_change'), ['id']) }}") }}
{{ select_except(source('src_ioc__svhbc', 'report_cell_change'), ['user_name']) }}
