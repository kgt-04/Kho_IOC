{{ config(alias='kho_ioc__sct_san_luong_xang_dau', post_hook="{{ reconcile(source('src_ioc__kho_ioc', 'sct_san_luong_xang_dau'), ['thu_tu']) }}") }}
{{ select_except(source('src_ioc__kho_ioc', 'sct_san_luong_xang_dau'), []) }}
