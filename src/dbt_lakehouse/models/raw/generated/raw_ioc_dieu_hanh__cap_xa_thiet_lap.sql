{{ config(alias='ioc_dieu_hanh__cap_xa_thiet_lap', post_hook="{{ reconcile(source('src_ioc__ioc_dieu_hanh', 'cap_xa_thiet_lap'), ['id']) }}") }}
{{ select_except(source('src_ioc__ioc_dieu_hanh', 'cap_xa_thiet_lap'), []) }}
