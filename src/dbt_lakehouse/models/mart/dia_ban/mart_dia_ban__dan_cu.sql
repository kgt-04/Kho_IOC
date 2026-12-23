{{ config(alias='dan_cu', tags=['crawl']) }}
-- Số thôn, tổ dân phố, số hộ, dân số theo xã, phường (đơn vị còn hoạt động, không có họ tên người).
-- Cố ý bỏ diện tích: cột dien_tich_km2 của nguồn lẫn đơn vị (tổng 21.813 km², gần gấp đôi diện tích tỉnh), chưa đáng tin.
select
    xa_phuong,
    count(*)                            as so_don_vi,
    count_if(loai = 'Thôn')             as so_thon,
    count_if(loai = 'Tổ')               as so_to_dan_pho,
    sum(so_ho)                          as tong_ho,
    sum(dan_so)                         as tong_dan_so
from {{ ref('stg_analytics_dan_cu') }}
group by 1
