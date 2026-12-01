-- Fact chỉ tiêu Tỉnh ủy (nguồn đã làm phẳng, chỉ số đã duyệt của đơn vị chủ trì).
select id as fact_id, chi_tieu_id, chi_tieu_ma, stt, chi_tieu as ten_chi_tieu, stt_cha, chi_tieu_cha as ten_chi_tieu_cha,
       dvt as don_vi_tinh, loai_ky_so_lieu, loai_so_lieu, ke_hoach_nam, ke_hoach_nam_chu,
       gia_tri, gia_tri_chu, ky_ma, ky_so_lieu as ten_ky, loai_ky, nam, ap_dung,
       linh_vuc_ma, linh_vuc, khoi_ma, khoi, chu_tri as don_vi_chu_tri, don_vi_chu_tri_ma,
       don_vi_cha, don_vi_cha_ma, nguoi_duyet, duyet_luc, cap_nhat_luc, thu_tu, nguon_ghi
from {{ ref('raw_tinh_uy__fact_data_model') }}
