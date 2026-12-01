-- Chỉ tiêu Tỉnh ủy: kế hoạch năm so với giá trị đã duyệt theo kỳ.
select fact_id, chi_tieu_ma, stt, ten_chi_tieu, don_vi_tinh, khoi, linh_vuc, don_vi_chu_tri, don_vi_cha,
       ky_ma, ten_ky, loai_ky, nam, loai_so_lieu, ke_hoach_nam, gia_tri, gia_tri_chu,
       case when ke_hoach_nam is not null and ke_hoach_nam <> 0 and gia_tri is not null
            then round(cast(gia_tri as double) / cast(ke_hoach_nam as double) * 100, 2) end as ty_le_dat_ke_hoach_pct,
       nguoi_duyet, duyet_luc
from {{ ref('stg_tinh_uy_chi_tieu') }}
