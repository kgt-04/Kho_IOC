{{ config(materialized='table') }}
{{ select_except(source('src_tinh_uy', 'fact_data_model'), []) }}
