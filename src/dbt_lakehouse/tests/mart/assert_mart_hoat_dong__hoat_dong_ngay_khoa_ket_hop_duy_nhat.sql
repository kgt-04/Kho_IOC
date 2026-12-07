{{ config(tags=['dq_uniqueness'], meta={'dimension': 'uniqueness', 'description': 'Khóa kết hợp (ngay, nhom_hanh_dong, action, ket_qua, kho) duy nhất trong bảng mart'}) }}
-- Mỗi tổ hợp (ngay, nhom_hanh_dong, action, ket_qua, kho) chỉ một dòng; trả về các tổ hợp bị trùng
select ngay, nhom_hanh_dong, action, ket_qua, kho, count(*) as so_dong
from {{ ref('mart_hoat_dong__hoat_dong_ngay') }}
group by ngay, nhom_hanh_dong, action, ket_qua, kho
having count(*) > 1
