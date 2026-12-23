{{ config(alias='bqlkcnct__phan_cong', post_hook="{{ reconcile(source('src_ioc__bqlkcnct', 'phan_cong'), ['id']) }}") }}
{{ select_except(source('src_ioc__bqlkcnct', 'phan_cong'), ['ho_ten']) }}
