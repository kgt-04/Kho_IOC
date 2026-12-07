{{ config(tags=['dq_uniqueness'], meta={'dimension': 'uniqueness', 'description': 'Khóa kết hợp (ma_nhom_quyen, da_xoa) duy nhất trong bảng mart'}) }}
-- Mỗi tổ hợp (ma_nhom_quyen, da_xoa) chỉ một dòng; trả về các tổ hợp bị trùng
select ma_nhom_quyen, da_xoa, count(*) as so_dong
from {{ ref('mart_hoat_dong__nguoi_dung_theo_nhom') }}
group by ma_nhom_quyen, da_xoa
having count(*) > 1
