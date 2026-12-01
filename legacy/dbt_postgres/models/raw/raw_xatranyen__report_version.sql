{{ config(materialized='table') }}
{{ select_except(source('src_xatranyen', 'report_version'), ['snapshot']) }}
