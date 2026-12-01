-- Chỉ tiêu Sở KHCN × kỳ: số nhập (nháp) và số đã duyệt.
select so_lieu_id, ma_chi_tieu, khoi, stt, ten_chi_tieu, don_vi_tinh, loai_ky, ky_ma, trang_thai,
       so_nhap, so_duyet, chu_duyet, nhap_luc_utc, trinh_luc_utc, duyet_luc_utc
from {{ ref('stg_skhcn_so_lieu') }}
where not chi_tieu_da_xoa
