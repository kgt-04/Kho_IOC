{{ config(alias='kho_ioc__skhcn_tram_bts_tk', post_hook="{{ reconcile(source('src_ioc__kho_ioc', 'skhcn_tram_bts_tk'), ['xa_phuong']) }}") }}
{{ select_except(source('src_ioc__kho_ioc', 'skhcn_tram_bts_tk'), []) }}
