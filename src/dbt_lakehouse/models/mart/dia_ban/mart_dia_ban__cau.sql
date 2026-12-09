{{ config(alias='cau', tags=['crawl']) }}
select * from {{ ref('stg_analytics_cau') }}
