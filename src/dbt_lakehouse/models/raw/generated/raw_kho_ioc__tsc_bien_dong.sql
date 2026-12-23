{{ config(alias='kho_ioc__tsc_bien_dong', post_hook="{{ reconcile(source('src_ioc__kho_ioc', 'tsc_bien_dong'), ['_id']) }}") }}
{{ select_except(source('src_ioc__kho_ioc', 'tsc_bien_dong'), []) }}
