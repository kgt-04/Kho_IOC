{{ config(alias='kho_ioc__cd_tuyen_duong', post_hook="{{ reconcile(source('src_ioc__kho_ioc', 'cd_tuyen_duong'), ['id']) }}") }}
{{ select_except(source('src_ioc__kho_ioc', 'cd_tuyen_duong'), []) }}
