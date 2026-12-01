{{ config(schema='mart_moi_truong', alias='gia_tri_moi_nhat') }}
-- Giá trị MỚI NHẤT mỗi (trạm, chỉ số) — bản đồ/thẻ trạng thái trên Metabase. Giờ hiển thị theo giờ VN.
with ranked as (
    select *,
        row_number() over (partition by ma_tram, ma_chi_so order by thoi_diem_do desc) as rn
    from {{ ref('fct_iot_measurements') }}
)
select
    ma_tram, ten_tram, loai_moi_truong, ma_don_vi_hanh_chinh, vi_do, kinh_do,
    ma_chi_so, ten_chi_so, nhom_chi_so, don_vi, gia_tri,
    cast(thoi_diem_do at time zone 'Asia/Ho_Chi_Minh' as timestamp(6)) as thoi_diem_do_vn,
    date_diff('minute', thoi_diem_do, current_timestamp)                as so_phut_tu_lan_do
from ranked
where rn = 1
