{{ config(materialized='table') }}
{{ select_except(source('src_public', 'user_org_unit'), []) }}
