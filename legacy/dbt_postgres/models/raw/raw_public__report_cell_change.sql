{{ config(materialized='table') }}
{{ select_except(source('src_public', 'report_cell_change'), []) }}
