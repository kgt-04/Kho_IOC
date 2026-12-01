{{ config(materialized='table') }}
{{ select_except(source('src_public', 'ioc_site'), []) }}
