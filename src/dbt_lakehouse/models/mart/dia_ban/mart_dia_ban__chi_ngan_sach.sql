{{ config(alias='chi_ngan_sach', tags=['crawl']) }}
-- Chi ngân sách theo xã, phường, tháng và chỉ tiêu (tỷ đồng). Cộng các ngày báo cáo trong tháng. Chỉ tiêu có cấp bậc: KHÔNG cộng các cấp với nhau (cấp 0 đã gồm cấp con).
select
    xa_phuong, nam, thang, ma_chi_tieu, noi_dung_chi_tieu, cap_chi_tieu,
    round(sum(nsdp_ty), 3)       as chi_nsdp_ty,
    round(sum(ns_tinh_ty), 3)    as chi_ns_tinh_ty,
    round(sum(ns_xa_ty), 3)      as chi_ns_xa_ty
from {{ ref('stg_analytics_ngan_sach_chi') }}
where nam is not null and thang is not null
group by 1, 2, 3, 4, 5, 6
