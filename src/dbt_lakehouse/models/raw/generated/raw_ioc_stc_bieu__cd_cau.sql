{{ config(alias='ioc_stc_bieu__cd_cau', post_hook="{{ reconcile(source('src_ioc__ioc_stc_bieu', 'cd_cau'), ['id']) }}") }}
{{ select_except(source('src_ioc__ioc_stc_bieu', 'cd_cau'), []) }}
