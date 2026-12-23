{{ config(alias='du_lich', tags=['crawl']) }}
-- Tài nguyên du lịch theo địa bàn và kiểu tài nguyên (kết quả điều tra).
select
    xa_phuong, kieu_tai_nguyen, kieu_di_san,
    count(*) as so_tai_nguyen
from {{ ref('stg_analytics_du_lich') }}
group by 1, 2, 3
