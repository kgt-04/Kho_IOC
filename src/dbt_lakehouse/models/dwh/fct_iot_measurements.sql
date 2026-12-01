-- Fact số đo trạm quan trắc IoT (pha 10a). Hạt: (ma_tram, ma_chi_so, thoi_diem_do).
-- gio = date_trunc giờ theo UTC (khớp time_bucket của TimescaleDB khi đối chiếu); ngay = ngày giờ VN.
select
    ma_tram,
    ma_chi_so,
    thoi_diem_do,
    date_trunc('hour', thoi_diem_do at time zone 'UTC')                       as gio,
    cast(thoi_diem_do at time zone 'Asia/Ho_Chi_Minh' as date)                as ngay,
    gia_tri,
    ten_tram,
    loai_moi_truong,
    ma_don_vi_hanh_chinh,
    vi_do,
    kinh_do,
    ten_chi_so,
    nhom_chi_so,
    don_vi,
    thoi_diem_lay
from {{ ref('stg_iot_measurements') }}
