{{ config(alias='ioc_stc_bieu__cd_doan_tuyen', post_hook="{{ reconcile(source('src_ioc__ioc_stc_bieu', 'cd_doan_tuyen'), ['id']) }}") }}
{{ select_except(source('src_ioc__ioc_stc_bieu', 'cd_doan_tuyen'), []) }}
