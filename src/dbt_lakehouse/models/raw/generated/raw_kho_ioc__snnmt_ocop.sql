{{ config(alias='kho_ioc__snnmt_ocop', post_hook="{{ reconcile(source('src_ioc__kho_ioc', 'snnmt_ocop'), ['thu_tu']) }}") }}
{{ select_except(source('src_ioc__kho_ioc', 'snnmt_ocop'), ['nguoi_dai_dien', 'so_dien_thoai']) }}
