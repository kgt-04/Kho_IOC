{{ config(alias='stpct__phan_cong', post_hook="{{ reconcile(source('src_ioc__stpct', 'phan_cong'), ['id']) }}") }}
{{ select_except(source('src_ioc__stpct', 'phan_cong'), ['ho_ten']) }}
