-- Phản ánh hiện trường (nguồn đã bỏ họ tên/SĐT/vị trí người gửi).
select id as phan_anh_id, ma_co_quan, nguon, ma_nguon, ma, ma_linh_vuc, linh_vuc, ma_to_dan_pho, to_dan_pho, khu_vuc,
       phong_xu_ly, thoi_diem_tiep_nhan_utc, han_xu_ly_utc, thoi_diem_xu_ly_utc, trang_thai, nap_luc_utc
from {{ ref('raw_ioc_dieu_hanh__phan_anh') }}
