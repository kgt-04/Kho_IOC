{{ config(alias='cho', tags=['crawl']) }}
select * from {{ ref('stg_analytics_cho') }}
