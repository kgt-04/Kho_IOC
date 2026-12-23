{{ config(alias='kho_ioc__skhcn_trang_thiet_bi_cntt_tk', post_hook="{{ reconcile(source('src_ioc__kho_ioc', 'skhcn_trang_thiet_bi_cntt_tk'), ['thu_tu']) }}") }}
{{ select_except(source('src_ioc__kho_ioc', 'skhcn_trang_thiet_bi_cntt_tk'), []) }}
