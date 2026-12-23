{{ config(alias='snnmtct__phan_cong', post_hook="{{ reconcile(source('src_ioc__snnmtct', 'phan_cong'), ['id']) }}") }}
{{ select_except(source('src_ioc__snnmtct', 'phan_cong'), ['ho_ten']) }}
