{{ config(alias='hq7ct__bieu', post_hook="{{ reconcile(source('src_ioc__hq7ct', 'bieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__hq7ct', 'bieu'), []) }}
