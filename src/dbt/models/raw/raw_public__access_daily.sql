{{ config(materialized='table') }}
{{ select_except(source('src_public', 'access_daily'), []) }}
