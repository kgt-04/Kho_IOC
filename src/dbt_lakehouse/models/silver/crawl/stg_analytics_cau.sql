{{ config(tags=['crawl']) }}
-- Cầu đường bộ (crawl): đổi tên cột, ép kiểu số, tách tên xã khỏi chuỗi JSON.
select
    ten_cau,
    ten_tuyen,
    ly_trinh_tim_chu                                          as ly_trinh,
    json_extract_scalar(try(json_parse(xa)), '$.ten')         as xa_phuong,
    coalesce(tinh_trang_ten, 'Chưa đánh giá')                 as tinh_trang,
    loai_ket_cau_ten                                          as loai_ket_cau,
    cap_ky_thuat_ten                                          as cap_ky_thuat,
    tai_trong_thiet_ke_ten                                    as tai_trong_thiet_ke,
    han_che_tai_trong = 'true'                                as han_che_tai_trong,
    cast(try_cast(nam_xay_dung as double) as integer)         as nam_xay_dung,
    try_cast(chieu_dai as double)                             as chieu_dai_m,
    try_cast(vi_do as double)                                 as vi_do,
    try_cast(kinh_do as double)                               as kinh_do,
    _first_seen_at                                            as _loaded_at   -- lần đầu thấy dòng này (đồng bộ 08:00/17:00 chỉ giữ bản mới nhất)
from {{ source('crawl_analytics', 'ext_sync__cau_mo__tbl_mo_thongtin_cauham_duongbo') }}
where _deleted_at is null
