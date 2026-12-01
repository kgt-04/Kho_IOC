{{ config(alias='ioc_stc_bieu__tsc_bien_dong', post_hook="{{ reconcile(source('src_ioc__ioc_stc_bieu', 'tsc_bien_dong'), ['_id']) }}") }}
{{ select_except(source('src_ioc__ioc_stc_bieu', 'tsc_bien_dong'), []) }}
