{{ config(alias='hq7ct__ke_hoach_lich_su', post_hook="{{ reconcile(source('src_ioc__hq7ct', 'ke_hoach_lich_su'), ['id']) }}") }}
{{ select_except(source('src_ioc__hq7ct', 'ke_hoach_lich_su'), []) }}
