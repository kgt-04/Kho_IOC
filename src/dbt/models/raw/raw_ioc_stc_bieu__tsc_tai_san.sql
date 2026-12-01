{{ config(materialized='table') }}
{{ select_except(source('src_ioc_stc_bieu', 'tsc_tai_san'), ['thong_tin_chung_nguoi_quan_ly']) }}
