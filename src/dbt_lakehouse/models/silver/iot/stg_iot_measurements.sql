-- Số đo trạm quan trắc tách từ JSON gốc (iceberg.raw.iot__stations_raw).
-- Hạt: (ma_tram, ma_chi_so, thoi_diem_do) — poller gửi mỗi chu kỳ nên trùng nhiều, giữ bản lấy MỚI NHẤT.
with src as (
    select
        station_code,
        from_iso8601_timestamp(fetched_at) as fetched_at,
        _kafka_partition,
        _kafka_offset,
        json_parse(payload) as j
    from {{ source('iot', 'iot__stations_raw') }}
    where payload is not null
),

params as (
    select
        s.station_code,
        s.fetched_at,
        s._kafka_partition,
        s._kafka_offset,
        s.j,
        p
    from src s
    cross join unnest(cast(json_extract(s.j, '$.parameters') as array(json))) as t (p)
),

parsed as (
    select
        coalesce(json_extract_scalar(j, '$.station.code'), station_code)     as ma_tram,
        json_extract_scalar(j, '$.station.name')                              as ten_tram,
        json_extract_scalar(j, '$.station.environment_type')                  as loai_moi_truong,
        json_extract_scalar(j, '$.station.admin_unit_key')                    as ma_don_vi_hanh_chinh,
        try_cast(json_extract_scalar(j, '$.station.lat') as double)           as vi_do,
        try_cast(json_extract_scalar(j, '$.station.lng') as double)           as kinh_do,
        json_extract_scalar(j, '$.station.connection_status')                 as trang_thai_ket_noi,
        json_extract_scalar(p, '$.code')                                      as ma_chi_so,
        json_extract_scalar(p, '$.name')                                      as ten_chi_so,
        json_extract_scalar(p, '$.group')                                     as nhom_chi_so,
        json_extract_scalar(p, '$.unit')                                      as don_vi,
        try_cast(json_extract_scalar(p, '$.value') as double)                 as gia_tri,
        cast(try(from_iso8601_timestamp(json_extract_scalar(p, '$.measured_at')))
             as timestamp(6) with time zone)                                 as thoi_diem_do,
        cast(fetched_at as timestamp(6) with time zone)                      as thoi_diem_lay,
        _kafka_partition,
        _kafka_offset
    from params
),

ranked as (
    select *,
        row_number() over (partition by ma_tram, ma_chi_so, thoi_diem_do
                           order by thoi_diem_lay desc, _kafka_offset desc) as rn
    from parsed
    where ma_chi_so is not null and thoi_diem_do is not null
)

select
    ma_tram, ten_tram, loai_moi_truong, ma_don_vi_hanh_chinh, vi_do, kinh_do, trang_thai_ket_noi,
    ma_chi_so, ten_chi_so, nhom_chi_so, don_vi, gia_tri, thoi_diem_do, thoi_diem_lay
from ranked
where rn = 1
