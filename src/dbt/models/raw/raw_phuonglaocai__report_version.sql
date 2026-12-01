{{ config(materialized='table') }}
{{ select_except(source('src_phuonglaocai', 'report_version'), ['snapshot']) }}
