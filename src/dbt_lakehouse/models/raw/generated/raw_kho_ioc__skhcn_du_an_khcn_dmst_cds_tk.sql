{{ config(alias='kho_ioc__skhcn_du_an_khcn_dmst_cds_tk', post_hook="{{ reconcile(source('src_ioc__kho_ioc', 'skhcn_du_an_khcn_dmst_cds_tk'), ['thu_tu']) }}") }}
{{ select_except(source('src_ioc__kho_ioc', 'skhcn_du_an_khcn_dmst_cds_tk'), []) }}
