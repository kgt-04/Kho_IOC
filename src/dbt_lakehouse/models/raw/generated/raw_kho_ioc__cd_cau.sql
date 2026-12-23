{{ config(alias='kho_ioc__cd_cau', post_hook="{{ reconcile(source('src_ioc__kho_ioc', 'cd_cau'), ['id']) }}") }}
{{ select_except(source('src_ioc__kho_ioc', 'cd_cau'), []) }}
