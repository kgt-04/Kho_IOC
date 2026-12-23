{{ config(alias='kho_ioc__nhat_ky_hut', post_hook="{{ reconcile(source('src_ioc__kho_ioc', 'nhat_ky_hut'), ['id']) }}") }}
{{ select_except(source('src_ioc__kho_ioc', 'nhat_ky_hut'), []) }}
