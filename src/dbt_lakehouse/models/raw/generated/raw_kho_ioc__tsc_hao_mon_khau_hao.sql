{{ config(alias='kho_ioc__tsc_hao_mon_khau_hao', post_hook="{{ reconcile(source('src_ioc__kho_ioc', 'tsc_hao_mon_khau_hao'), ['_id']) }}") }}
{{ select_except(source('src_ioc__kho_ioc', 'tsc_hao_mon_khau_hao'), []) }}
