{{ config(alias='kho_ioc__cd_doan_tuyen', post_hook="{{ reconcile(source('src_ioc__kho_ioc', 'cd_doan_tuyen'), ['id']) }}") }}
{{ select_except(source('src_ioc__kho_ioc', 'cd_doan_tuyen'), []) }}
