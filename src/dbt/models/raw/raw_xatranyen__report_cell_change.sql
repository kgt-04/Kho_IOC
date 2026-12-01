{{ config(materialized='table') }}
{{ select_except(source('src_xatranyen', 'report_cell_change'), []) }}
