{{ config(alias='cho', tags=['crawl']) }}
-- Chợ trên địa bàn cho dashboard "8. Địa bàn": lấy nguyên silver, không có dữ liệu cá nhân.
select * from {{ ref('stg_analytics_cho') }}
