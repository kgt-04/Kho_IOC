{{ config(tags=['crawl']) }}
-- Chợ (crawl): đổi tên cột, ép kiểu số, thay giá trị trống bằng nhãn "Chưa xếp hạng", "Chưa rõ".
select
    ten_cho,
    dia_chi                                              as xa_phuong,
    tinh_trang_hoat_dong                                 as tinh_trang,
    coalesce(xep_hang_cho, 'Chưa xếp hạng')              as hang_cho,
    coalesce(hinh_thuc_dau_tu, 'Chưa rõ')                as hinh_thuc_dau_tu,
    mo_hinh_to_chuc_quan_ly_cho                          as mo_hinh_quan_ly,
    he_thong_pccc,
    nha_ve_sinh_nuoc_sinh_hoat                           as ve_sinh_nuoc,
    try_cast(nam_dau_tu_xay_dung_cho as integer)         as nam_xay_dung,
    try_cast(so_ho_kinh_doanh_co_dinh_ho as integer)     as so_ho_kinh_doanh,
    try_cast(dien_tich_dat_cho_m2 as double)             as dien_tich_dat_m2,
    try_cast(tong_von_dau_tu_cho_trieu_dong as double)   as von_dau_tu_trieu,
    _first_seen_at                                       as _loaded_at   -- lần đầu thấy dòng này (đồng bộ 08:00/17:00 chỉ giữ bản mới nhất)
from {{ source('crawl_analytics', 'ext_sync__cho_mo__tbl_mo_thongtin_cho') }}
where _deleted_at is null
