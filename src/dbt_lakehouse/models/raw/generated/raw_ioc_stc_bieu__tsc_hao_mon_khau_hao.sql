{{ config(alias='ioc_stc_bieu__tsc_hao_mon_khau_hao', post_hook="{{ reconcile(source('src_ioc__ioc_stc_bieu', 'tsc_hao_mon_khau_hao'), ['_id']) }}") }}
{{ select_except(source('src_ioc__ioc_stc_bieu', 'tsc_hao_mon_khau_hao'), []) }}
