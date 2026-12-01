{{ config(alias='ioc_stc_bieu__tsc_kiem_ke', post_hook="{{ reconcile(source('src_ioc__ioc_stc_bieu', 'tsc_kiem_ke'), ['_id']) }}") }}
{{ select_except(source('src_ioc__ioc_stc_bieu', 'tsc_kiem_ke'), []) }}
