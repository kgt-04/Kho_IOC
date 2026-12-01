{{ config(materialized='table') }}
{{ select_except(source('src_public', 'AspNetUserRoles'), []) }}
