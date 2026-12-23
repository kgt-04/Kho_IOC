{{ config(alias='sytct__phan_cong', post_hook="{{ reconcile(source('src_ioc__sytct', 'phan_cong'), ['id']) }}") }}
{{ select_except(source('src_ioc__sytct', 'phan_cong'), ['ho_ten']) }}
