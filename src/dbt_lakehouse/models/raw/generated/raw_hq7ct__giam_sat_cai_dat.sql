{{ config(alias='hq7ct__giam_sat_cai_dat', post_hook="{{ reconcile(source('src_ioc__hq7ct', 'giam_sat_cai_dat'), ['id']) }}") }}
{{ select_except(source('src_ioc__hq7ct', 'giam_sat_cai_dat'), []) }}
