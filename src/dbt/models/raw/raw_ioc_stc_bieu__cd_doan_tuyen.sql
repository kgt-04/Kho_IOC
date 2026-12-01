{{ config(materialized='table') }}
{{ select_except(source('src_ioc_stc_bieu', 'cd_doan_tuyen'), []) }}
