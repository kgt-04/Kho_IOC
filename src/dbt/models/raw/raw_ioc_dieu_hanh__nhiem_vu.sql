{{ config(materialized='table') }}
{{ select_except(source('src_ioc_dieu_hanh', 'nhiem_vu'), []) }}
