{{ config(materialized='table') }}
{{ select_except(source('src_syt', 'report_version'), ['snapshot']) }}
