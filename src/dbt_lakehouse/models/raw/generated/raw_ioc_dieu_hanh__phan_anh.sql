{{ config(alias='ioc_dieu_hanh__phan_anh', post_hook="{{ reconcile(source('src_ioc__ioc_dieu_hanh', 'phan_anh'), ['id']) }}") }}
{{ select_except(source('src_ioc__ioc_dieu_hanh', 'phan_anh'), []) }}
