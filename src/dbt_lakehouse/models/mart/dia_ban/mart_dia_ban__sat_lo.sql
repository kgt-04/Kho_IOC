{{ config(alias='sat_lo', tags=['crawl']) }}
-- Khu vực nguy cơ sạt lở đất, lũ quét theo xã, phường và mức độ nguy cơ.
select
    xa_phuong, muc_do_nguy_co,
    count(*)                       as so_diem,
    sum(so_ho_anh_huong)           as so_ho_anh_huong,
    sum(so_khau_anh_huong)         as so_khau_anh_huong
from {{ ref('stg_analytics_sat_lo') }}
group by 1, 2
