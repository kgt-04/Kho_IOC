{{ config(tags=['crawl']) }}
-- Khu vực nguy cơ sạt lở đất, lũ quét (CSDL Mở). Cố ý KHÔNG lấy địa chỉ cụ thể và mô tả.
select
    coalesce(xa_phuong, 'Chưa rõ')                           as xa_phuong,
    coalesce(muc_do_nguy_co, 'Chưa đánh giá')                as muc_do_nguy_co,
    cast(try_cast(so_ho_bi_anh_huong as double) as integer)  as so_ho_anh_huong,
    cast(try_cast(so_khau_bi_anh_huong as double) as integer) as so_khau_anh_huong
from {{ source('crawl_analytics', 'ext_sync__sat_lo_mo__tbl_mo_thongtin_khuvuc_nguyco_satlo_luquet') }}
where _deleted_at is null
