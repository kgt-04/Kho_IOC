{{ config(alias='kho_ioc__tsc_tai_san', post_hook="{{ reconcile(source('src_ioc__kho_ioc', 'tsc_tai_san'), ['_id']) }}") }}
{{ select_except(source('src_ioc__kho_ioc', 'tsc_tai_san'), ['thong_tin_chung_nguoi_quan_ly']) }}
