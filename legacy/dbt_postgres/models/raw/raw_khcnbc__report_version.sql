{{ config(materialized='table') }}
{{ select_except(source('src_khcnbc', 'report_version'), ['snapshot']) }}
