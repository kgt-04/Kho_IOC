-- Nhiệm vụ điều hành: lấy từ schema ioc_dieu_hanh, giữ nguyên cột, đặt khóa nhiem_vu_id.
select id as nhiem_vu_id, ma_co_quan, nguon, ma_nguon, trich_yeu, don_vi_chu_tri, ngay_giao, han_hoan_thanh,
       ngay_hoan_thanh, trang_thai, phan_tram, nhom, thuong_xuyen, tien_do, nap_luc_utc, cap_nhat_luc_utc
from {{ ref('raw_ioc_dieu_hanh__nhiem_vu') }}
