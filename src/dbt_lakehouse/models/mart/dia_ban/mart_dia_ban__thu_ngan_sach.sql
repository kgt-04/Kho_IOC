{{ config(alias='thu_ngan_sach', tags=['crawl']) }}
-- Thu ngân sách theo xã, phường, tháng và cấp ngân sách (tỷ đồng). Cộng các khoản kết sổ trong tháng, kể cả khoản điều chỉnh âm.
select
    xa_phuong, nam, thang, cap_ngan_sach,
    round(sum(thu_dong) / 1e9, 3)    as thu_ty_dong,
    count(*)                         as so_khoan
from {{ ref('stg_analytics_ngan_sach_thu') }}
where nam is not null and thang is not null
group by 1, 2, 3, 4
