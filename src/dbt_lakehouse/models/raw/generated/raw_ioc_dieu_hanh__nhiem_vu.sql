{{ config(alias='ioc_dieu_hanh__nhiem_vu', post_hook="{{ reconcile(source('src_ioc__ioc_dieu_hanh', 'nhiem_vu'), ['id']) }}") }}
{{ select_except(source('src_ioc__ioc_dieu_hanh', 'nhiem_vu'), []) }}
