{{ config(materialized='table') }}
{{ select_except(source('src_public', 'dl_gia_tri'), []) }}
