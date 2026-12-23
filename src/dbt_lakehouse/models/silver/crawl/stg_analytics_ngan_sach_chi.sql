{{ config(tags=['crawl']) }}
-- Chi ngân sách theo xã, phường và chỉ tiêu (tỷ đồng): mỗi dòng là một ngày báo cáo. Chỉ tiêu có cấp bậc: số khoảng trắng đầu tên chỉ tiêu = cấp (0 là tổng).
select distinct
    nguon_xa                                                              as xa_phuong,
    try_cast(regexp_extract(nam_bao_cao, '[0-9]+') as integer)            as nam,
    try_cast(regexp_extract(thang_bao_cao, '[0-9]+') as integer)          as thang,
    try_cast(regexp_extract(ngay_bao_cao, '[0-9]+') as integer)           as ngay,
    ma_chi_tieu,
    trim(replace(noi_dung_chi_tieu, chr(160), ' '))                       as noi_dung_chi_tieu,
    cast(length(noi_dung_chi_tieu) - length(ltrim(replace(noi_dung_chi_tieu, chr(160), ' '))) as integer) / 4 as cap_chi_tieu,
    try_cast(nsdp_ty_dong as double)                                      as nsdp_ty,
    try_cast(ns_cap_tinh_ty_dong as double)                               as ns_tinh_ty,
    try_cast(ns_cap_xa_ty_dong as double)                                 as ns_xa_ty,
    try_cast(nstw_ty_dong as double)                                      as nstw_ty
from {{ source('crawl_analytics', 'ext_sync__chi_ns__tk_csdl_chingansach_chitieu') }}
where _deleted_at is null and noi_dung_chi_tieu is not null
