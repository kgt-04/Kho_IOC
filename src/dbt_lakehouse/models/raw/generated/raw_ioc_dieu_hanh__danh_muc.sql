{{ config(alias='ioc_dieu_hanh__danh_muc', post_hook="{{ reconcile(source('src_ioc__ioc_dieu_hanh', 'danh_muc'), ['id']) }}") }}
{{ select_except(source('src_ioc__ioc_dieu_hanh', 'danh_muc'), []) }}
