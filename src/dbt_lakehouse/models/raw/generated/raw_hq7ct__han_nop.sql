{{ config(alias='hq7ct__han_nop', post_hook="{{ reconcile(source('src_ioc__hq7ct', 'han_nop'), ['loai_ky']) }}") }}
{{ select_except(source('src_ioc__hq7ct', 'han_nop'), []) }}
