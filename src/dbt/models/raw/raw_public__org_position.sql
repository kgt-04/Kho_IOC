{{ config(materialized='table') }}
{{ select_except(source('src_public', 'org_position'), []) }}
