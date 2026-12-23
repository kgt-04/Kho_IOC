{{ config(alias='vpubct__phan_cong', post_hook="{{ reconcile(source('src_ioc__vpubct', 'phan_cong'), ['id']) }}") }}
{{ select_except(source('src_ioc__vpubct', 'phan_cong'), ['ho_ten']) }}
