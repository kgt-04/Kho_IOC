{{ config(alias='tttct__phan_cong', post_hook="{{ reconcile(source('src_ioc__tttct', 'phan_cong'), ['id']) }}") }}
{{ select_except(source('src_ioc__tttct', 'phan_cong'), ['ho_ten']) }}
