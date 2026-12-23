{{ config(tags=['crawl']) }}
-- Cửa hàng xăng dầu (CSDL Mở): bảng nguồn lặp mỗi cửa hàng nhiều dòng, giữ 1 dòng/cửa hàng (dòng thấy sau cùng).
-- Cố ý KHÔNG lấy cột liên hệ và địa chỉ (điện thoại, email, địa chỉ doanh nghiệp, số nhà).
select
    ten_cua_hang,
    coalesce(ten_phuong_xa, 'Chưa rõ')                       as xa_phuong,
    try_cast(dien_tich_cua_hang_m2 as double)                as dien_tich_m2,
    coalesce(co_he_thong_chong_set = 'Có', false)            as co_chong_set,
    cast(try_cast(so_cot_bom as double) as integer)          as so_cot_bom,
    cast(try_cast(so_voi_bom as double) as integer)          as so_voi_bom
from (
    select *, row_number() over (partition by ten_cua_hang order by _first_seen_at desc) as rn
    from {{ source('crawl_analytics', 'ext_sync__xd_mo__tbl_mo_thongtin_cuahang_xangdau') }}
    where _deleted_at is null and ten_cua_hang is not null
)
where rn = 1
