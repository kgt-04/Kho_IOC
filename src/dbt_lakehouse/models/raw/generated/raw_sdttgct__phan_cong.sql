{{ config(alias='sdttgct__phan_cong', post_hook="{{ reconcile(source('src_ioc__sdttgct', 'phan_cong'), ['id']) }}") }}
{{ select_except(source('src_ioc__sdttgct', 'phan_cong'), ['ho_ten']) }}
