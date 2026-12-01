{{ config(materialized='table') }}
{{ select_except(source('src_ioc_stc_bieu', 'tsc_kiem_ke'), []) }}
