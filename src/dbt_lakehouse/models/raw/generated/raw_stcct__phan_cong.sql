{{ config(alias='stcct__phan_cong', post_hook="{{ reconcile(source('src_ioc__stcct', 'phan_cong'), ['id']) }}") }}
{{ select_except(source('src_ioc__stcct', 'phan_cong'), ['ho_ten']) }}
