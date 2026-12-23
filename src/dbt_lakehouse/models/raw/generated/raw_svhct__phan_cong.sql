{{ config(alias='svhct__phan_cong', post_hook="{{ reconcile(source('src_ioc__svhct', 'phan_cong'), ['id']) }}") }}
{{ select_except(source('src_ioc__svhct', 'phan_cong'), ['ho_ten']) }}
