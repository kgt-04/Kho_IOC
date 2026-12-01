{{ config(alias='nguoi_dung_theo_nhom') }}
-- Số người dùng theo nhóm quyền (tổng hợp, không có định danh)
select coalesce(ma_nhom_quyen, 'Chưa gán') as ma_nhom_quyen, da_xoa, count(*) as so_nguoi_dung
from {{ ref('dim_nguoi_dung') }}
group by 1, 2
