{{ config(materialized='table') }}
{{ select_except(source('src_public', 'platform_tenant'), []) }}
