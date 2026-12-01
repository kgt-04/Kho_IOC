{{ config(materialized='table') }}
{{ select_except(source('src_public', 'report_chuoi_duyet'), []) }}
