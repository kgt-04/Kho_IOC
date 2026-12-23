{{ config(alias='thuect__phan_cong', post_hook="{{ reconcile(source('src_ioc__thuect', 'phan_cong'), ['id']) }}") }}
{{ select_except(source('src_ioc__thuect', 'phan_cong'), ['ho_ten']) }}
