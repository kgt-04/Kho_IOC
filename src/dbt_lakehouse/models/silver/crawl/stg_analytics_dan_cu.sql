{{ config(tags=['crawl']) }}
-- Địa giới hành chính cấp thôn/tổ dân phố (CSDL Mở), chỉ đơn vị còn hoạt động.
-- Bảng nguồn lặp một thôn/tổ nhiều dòng (mỗi dòng một thôn tiền thân, có thôn lặp tới 7 lần) nên giữ 1 dòng cho mỗi (xã, tên thôn/tổ), nếu không tổng dân số bị nhân lên.
-- Cố ý KHÔNG lấy họ tên bí thư chi bộ, trưởng thôn/tổ trưởng và mật độ dân số theo người.
select
    xa_phuong, ten, loai, so_ho, dan_so, dien_tich_km2
from (
    select
        coalesce(ten_don_vi, 'Chưa rõ')                       as xa_phuong,
        ten_thon_to_dan_pho                                   as ten,
        coalesce(loai_thon_to_dan_pho, 'Khác')                as loai,
        try_cast(so_ho_gia_dinh as double)                    as so_ho,
        try_cast(dan_so_nguoi as double)                      as dan_so,
        try_cast(dien_tich_km2 as double)                     as dien_tich_km2,
        row_number() over (partition by ten_don_vi, ten_thon_to_dan_pho order by _first_seen_at desc) as rn
    from {{ source('crawl_analytics', 'ext_sync__dgh_mo__tbl_mo_diagioihanhchinh') }}
    where _deleted_at is null and trang_thai_hoat_dong = 'Đang hoạt động' and ten_thon_to_dan_pho is not null
)
where rn = 1
