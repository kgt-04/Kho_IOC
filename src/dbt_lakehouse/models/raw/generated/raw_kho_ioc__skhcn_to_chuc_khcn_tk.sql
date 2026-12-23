{{ config(alias='kho_ioc__skhcn_to_chuc_khcn_tk', post_hook="{{ reconcile(source('src_ioc__kho_ioc', 'skhcn_to_chuc_khcn_tk'), ['thu_tu']) }}") }}
{{ select_except(source('src_ioc__kho_ioc', 'skhcn_to_chuc_khcn_tk'), ['tong_so_nhan_luc']) }}
