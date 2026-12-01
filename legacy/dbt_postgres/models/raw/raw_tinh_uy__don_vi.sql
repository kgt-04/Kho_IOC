{{ config(materialized='table') }}
{{ select_except(source('src_tinh_uy', 'don_vi'), []) }}
