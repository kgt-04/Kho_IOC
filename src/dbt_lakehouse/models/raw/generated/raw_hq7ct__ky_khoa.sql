{{ config(alias='hq7ct__ky_khoa', post_hook="{{ reconcile(source('src_ioc__hq7ct', 'ky_khoa'), ['ky_ma']) }}") }}
{{ select_except(source('src_ioc__hq7ct', 'ky_khoa'), []) }}
