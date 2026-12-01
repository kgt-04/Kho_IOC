{{ config(materialized='table') }}
{{ select_except(source('src_skhcn', 'so_lieu'), []) }}
