{{ config(materialized='table') }}
{{ select_except(source('src_skhcn', 'nhom'), []) }}
