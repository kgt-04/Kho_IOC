{{ config(alias='kho_ioc__tsc_kiem_ke', post_hook="{{ reconcile(source('src_ioc__kho_ioc', 'tsc_kiem_ke'), ['_id']) }}") }}
{{ select_except(source('src_ioc__kho_ioc', 'tsc_kiem_ke'), []) }}
