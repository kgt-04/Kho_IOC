{{ config(alias='ioc_stc_bieu__cd_tuyen_duong', post_hook="{{ reconcile(source('src_ioc__ioc_stc_bieu', 'cd_tuyen_duong'), ['id']) }}") }}
{{ select_except(source('src_ioc__ioc_stc_bieu', 'cd_tuyen_duong'), []) }}
