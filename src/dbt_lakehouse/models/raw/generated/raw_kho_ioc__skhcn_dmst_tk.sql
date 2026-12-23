{{ config(alias='kho_ioc__skhcn_dmst_tk', post_hook="{{ reconcile(source('src_ioc__kho_ioc', 'skhcn_dmst_tk'), ['stt']) }}") }}
{{ select_except(source('src_ioc__kho_ioc', 'skhcn_dmst_tk'), []) }}
