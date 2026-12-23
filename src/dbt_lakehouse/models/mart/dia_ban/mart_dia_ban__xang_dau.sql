{{ config(alias='xang_dau', tags=['crawl']) }}
-- Cửa hàng xăng dầu theo xã, phường (tổng hợp, không có liên hệ).
select
    xa_phuong,
    count(*)                              as so_cua_hang,
    sum(dien_tich_m2)                     as tong_dien_tich_m2,
    sum(so_cot_bom)                       as tong_cot_bom,
    count_if(co_chong_set)                as co_chong_set
from {{ ref('stg_analytics_xang_dau') }}
group by 1
