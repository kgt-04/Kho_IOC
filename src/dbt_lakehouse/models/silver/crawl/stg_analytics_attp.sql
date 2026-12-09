{{ config(tags=['crawl']) }}
-- Cố ý KHÔNG lấy cột cá nhân: tên chủ cơ sở, tên cơ sở (thường chứa tên người), điện thoại, địa chỉ.
select
    coalesce(loai_hinh, 'Chưa rõ')                                       as loai_hinh,
    coalesce(phan_tuyen_quan_ly, 'Chưa rõ')                              as phan_tuyen,
    xa_phuong,
    try_cast(try(date_parse(ngay_cap_gcn_attp, '%d-%m-%Y')) as date)     as ngay_cap_gcn,
    try_cast(try(date_parse(ngay_het_han_gcn_attp, '%d-%m-%Y')) as date) as ngay_het_han_gcn,
    _loaded_at
from {{ source('crawl_analytics', 'ext_analytics__csdl_mo_an_toan_thuc_pham__tbl_mo_antoanthucpham') }}
