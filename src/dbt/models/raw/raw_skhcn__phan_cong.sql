{{ config(materialized='table') }}
{{ select_except(source('src_skhcn', 'phan_cong'), []) }}
