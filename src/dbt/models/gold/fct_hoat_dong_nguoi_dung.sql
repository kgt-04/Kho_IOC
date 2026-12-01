-- Hoạt động theo ngày × hành động (BI lọc la_hanh_vi_giao_dien để bỏ nhiễu ui.*).
select ngay, nhom_hanh_dong, action, la_hanh_vi_giao_dien, ket_qua, kho,
       count(*) as so_luot, count(distinct actor_user_id) as so_nguoi_dung
from {{ ref('stg_audit_record') }}
group by 1, 2, 3, 4, 5, 6
