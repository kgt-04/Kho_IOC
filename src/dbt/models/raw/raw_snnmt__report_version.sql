{{ config(materialized='table') }}
{{ select_except(source('src_snnmt', 'report_version'), ['snapshot']) }}
