{{ config(alias='cau', tags=['crawl']) }}
-- Cầu đường bộ cho dashboard "8. Địa bàn": lấy nguyên silver, không có dữ liệu cá nhân.
select * from {{ ref('stg_analytics_cau') }}
