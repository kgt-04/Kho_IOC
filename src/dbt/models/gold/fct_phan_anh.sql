-- Phản ánh hiện trường (đã ẩn danh ở nguồn).
select phan_anh_id, ma_co_quan, nguon, ma, ma_linh_vuc, linh_vuc, to_dan_pho, khu_vuc, phong_xu_ly, trang_thai,
       thoi_diem_tiep_nhan_utc, han_xu_ly_utc, thoi_diem_xu_ly_utc,
       extract(epoch from (thoi_diem_xu_ly_utc - thoi_diem_tiep_nhan_utc)) / 3600.0 as gio_xu_ly,
       (thoi_diem_xu_ly_utc is not null and han_xu_ly_utc is not null and thoi_diem_xu_ly_utc > han_xu_ly_utc) as xu_ly_tre
from {{ ref('stg_dieu_hanh_phan_anh') }}
