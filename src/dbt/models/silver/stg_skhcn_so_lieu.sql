-- Số liệu Sở KHCN: ô chỉ tiêu × kỳ. Số duyệt chỉ có khi trang_thai = da_duyet.
select s.id as so_lieu_id, s.chi_tieu_id, c.ma as ma_chi_tieu, c.khoi, c.stt, c.ten as ten_chi_tieu,
       c.don_vi_tinh, c.loai_ky, s.ky_ma, s.trang_thai, s.phien_ban,
       s.gia_tri_so as so_nhap, s.gia_tri_so_duyet as so_duyet, s.gia_tri_chu_duyet as chu_duyet,
       s.nhap_luc_utc, s.trinh_luc_utc, s.duyet_luc_utc, s.nop_lan_dau_utc,
       (c.xoa_luc_utc is not null) as chi_tieu_da_xoa
from {{ ref('raw_skhcn__so_lieu') }} s
left join {{ ref('raw_skhcn__chi_tieu') }} c on c.id = s.chi_tieu_id
