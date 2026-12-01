-- Nhiệm vụ điều hành; quá hạn tính theo ngày chạy pipeline.
select nhiem_vu_id, ma_co_quan, nguon, ma_nguon, trich_yeu, don_vi_chu_tri, ngay_giao, han_hoan_thanh, ngay_hoan_thanh,
       trang_thai, phan_tram, nhom, thuong_xuyen,
       (ngay_hoan_thanh is null and han_hoan_thanh < current_date) as qua_han,
       (ngay_hoan_thanh is not null and han_hoan_thanh is not null and ngay_hoan_thanh > han_hoan_thanh) as hoan_thanh_tre
from {{ ref('stg_dieu_hanh_nhiem_vu') }}
