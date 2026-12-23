{{ config(alias='snvct__phan_cong', post_hook="{{ reconcile(source('src_ioc__snvct', 'phan_cong'), ['id']) }}") }}
{{ select_except(source('src_ioc__snvct', 'phan_cong'), ['ho_ten']) }}
