{{ config(alias='sngvct__phan_cong', post_hook="{{ reconcile(source('src_ioc__sngvct', 'phan_cong'), ['id']) }}") }}
{{ select_except(source('src_ioc__sngvct', 'phan_cong'), ['ho_ten']) }}
