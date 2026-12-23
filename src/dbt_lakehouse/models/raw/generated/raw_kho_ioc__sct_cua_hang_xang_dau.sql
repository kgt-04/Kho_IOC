{{ config(alias='kho_ioc__sct_cua_hang_xang_dau', post_hook="{{ reconcile(source('src_ioc__kho_ioc', 'sct_cua_hang_xang_dau'), ['thu_tu']) }}") }}
{{ select_except(source('src_ioc__kho_ioc', 'sct_cua_hang_xang_dau'), ['dia_chi_so_nha_ten_duong']) }}
