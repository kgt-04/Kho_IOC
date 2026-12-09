{{ config(alias='attp', tags=['crawl']) }}
-- Chỉ số tổng hợp theo xã, loại hình: không có dòng nào về một cơ sở cụ thể.
select
    xa_phuong, loai_hinh, phan_tuyen,
    count(*)                                                                  as so_co_so,
    count_if(ngay_cap_gcn is not null)                                        as co_ngay_cap_gcn,
    count_if(ngay_het_han_gcn < current_date)                                 as gcn_het_han,
    count_if(ngay_het_han_gcn between current_date and date_add('day', 90, current_date)) as gcn_sap_het_han_90_ngay
from {{ ref('stg_analytics_attp') }}
group by 1, 2, 3
