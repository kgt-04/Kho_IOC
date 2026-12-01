{{ config(materialized='table') }}
{{ select_except(source('src_public', 'audit_record'), []) }}
