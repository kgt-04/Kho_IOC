{{ config(alias='bqlkktct__phan_cong', post_hook="{{ reconcile(source('src_ioc__bqlkktct', 'phan_cong'), ['id']) }}") }}
{{ select_except(source('src_ioc__bqlkktct', 'phan_cong'), ['ho_ten']) }}
