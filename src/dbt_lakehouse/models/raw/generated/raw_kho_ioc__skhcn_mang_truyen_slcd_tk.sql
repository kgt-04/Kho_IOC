{{ config(alias='kho_ioc__skhcn_mang_truyen_slcd_tk', post_hook="{{ reconcile(source('src_ioc__kho_ioc', 'skhcn_mang_truyen_slcd_tk'), ['thu_tu']) }}") }}
{{ select_except(source('src_ioc__kho_ioc', 'skhcn_mang_truyen_slcd_tk'), []) }}
