{{ config(materialized='table') }}
{{ select_except(source('src_public', 'background_job_run'), []) }}
