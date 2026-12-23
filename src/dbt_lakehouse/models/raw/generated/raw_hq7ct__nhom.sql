{{ config(alias='hq7ct__nhom', post_hook="{{ reconcile(source('src_ioc__hq7ct', 'nhom'), ['id']) }}") }}
{{ select_except(source('src_ioc__hq7ct', 'nhom'), []) }}
