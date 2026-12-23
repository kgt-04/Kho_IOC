{{ config(alias='bts', tags=['crawl']) }}
-- Trạm BTS theo xã, phường và nhà mạng: số trạm, 4G/5G, giấy kiểm định đã hết hạn hoặc sắp hết hạn trong 90 ngày.
select
    xa_phuong, don_vi_quan_ly,
    count(*)                                                                                       as so_tram,
    count_if(co_4g)                                                                                as tram_4g,
    count_if(co_5g)                                                                                as tram_5g,
    count_if(ngay_het_han_kiem_dinh < current_date)                                                as kiem_dinh_het_han,
    count_if(ngay_het_han_kiem_dinh between current_date and date_add('day', 90, current_date))    as kiem_dinh_sap_het_han_90_ngay,
    round(avg(do_cao_cot_m), 1)                                                                    as do_cao_cot_tb_m
from {{ ref('stg_analytics_bts') }}
group by 1, 2
