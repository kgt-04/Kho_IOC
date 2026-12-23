{{ config(alias='hq7ct__ke_hoach', post_hook="{{ reconcile(source('src_ioc__hq7ct', 'ke_hoach'), ['id']) }}") }}
{{ select_except(source('src_ioc__hq7ct', 'ke_hoach'), []) }}
