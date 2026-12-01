{{ config(schema='mart_moi_truong', alias='theo_gio') }}
-- Tổng hợp theo giờ mỗi (trạm, chỉ số): trung bình / nhỏ nhất / lớn nhất / số lần đo. gio_vn = giờ VN.
select
    ma_tram,
    max(ten_tram)                                                      as ten_tram,
    ma_chi_so,
    max(ten_chi_so)                                                    as ten_chi_so,
    max(don_vi)                                                        as don_vi,
    gio                                                                as gio_utc,
    cast(gio at time zone 'Asia/Ho_Chi_Minh' as timestamp(6))          as gio_vn,
    avg(gia_tri)                                                       as gia_tri_tb,
    min(gia_tri)                                                       as gia_tri_min,
    max(gia_tri)                                                       as gia_tri_max,
    count(*)                                                           as so_lan_do
from {{ ref('fct_iot_measurements') }}
group by ma_tram, ma_chi_so, gio
