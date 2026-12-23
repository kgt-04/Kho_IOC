{{ config(alias='hq7ct__chi_tieu', post_hook="{{ reconcile(source('src_ioc__hq7ct', 'chi_tieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__hq7ct', 'chi_tieu'), []) }}
