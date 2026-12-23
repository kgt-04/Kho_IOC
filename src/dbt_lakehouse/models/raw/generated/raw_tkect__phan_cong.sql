{{ config(alias='tkect__phan_cong', post_hook="{{ reconcile(source('src_ioc__tkect', 'phan_cong'), ['id']) }}") }}
{{ select_except(source('src_ioc__tkect', 'phan_cong'), ['ho_ten']) }}
