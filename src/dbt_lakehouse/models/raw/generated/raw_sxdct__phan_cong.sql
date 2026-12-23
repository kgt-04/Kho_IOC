{{ config(alias='sxdct__phan_cong', post_hook="{{ reconcile(source('src_ioc__sxdct', 'phan_cong'), ['id']) }}") }}
{{ select_except(source('src_ioc__sxdct', 'phan_cong'), ['ho_ten']) }}
