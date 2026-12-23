{{ config(alias='sctct__phan_cong', post_hook="{{ reconcile(source('src_ioc__sctct', 'phan_cong'), ['id']) }}") }}
{{ select_except(source('src_ioc__sctct', 'phan_cong'), ['ho_ten']) }}
