{{ config(materialized='table') }}
{{ select_except(source('src_phuonglaocai', 'report_cell_change'), []) }}
