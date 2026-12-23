{{ config(alias='hq7ct__phan_cong', post_hook="{{ reconcile(source('src_ioc__hq7ct', 'phan_cong'), ['id']) }}") }}
{{ select_except(source('src_ioc__hq7ct', 'phan_cong'), ['ho_ten']) }}
