{{ config(alias='catct__phan_cong', post_hook="{{ reconcile(source('src_ioc__catct', 'phan_cong'), ['id']) }}") }}
{{ select_except(source('src_ioc__catct', 'phan_cong'), ['ho_ten']) }}
