{{ config(tags=['crawl']) }}
-- Thu ngân sách theo xã, phường: mỗi dòng là các khoản kết sổ trong một ngày, theo cấp ngân sách (đồng; có thể âm do điều chỉnh).
-- Nguồn gom 99 xã vào một bảng (cột nguon_xa). Chỉ chỉ tiêu địa bàn, không có dữ liệu cá nhân.
select distinct
    nguon_xa                                                              as xa_phuong,
    try_cast(regexp_extract(nam_ket_so, '[0-9]+') as integer)             as nam,
    try_cast(regexp_extract(thang_ket_so, '[0-9]+') as integer)           as thang,
    try_cast(regexp_extract(ngay_ket_so, '[0-9]+') as integer)            as ngay,
    case lower(trim(ten_cap_ngan_sach))
        when 'ngân sách cấp huyện' then 'Ngân sách cấp huyện'
        else trim(ten_cap_ngan_sach)
    end                                                                   as cap_ngan_sach,
    try_cast(tong_thu as double)                                          as thu_dong
from {{ source('crawl_analytics', 'ext_sync__thu_ns__tk_thungansach_v4_thunsnn_capns') }}
where _deleted_at is null and try_cast(tong_thu as double) is not null
