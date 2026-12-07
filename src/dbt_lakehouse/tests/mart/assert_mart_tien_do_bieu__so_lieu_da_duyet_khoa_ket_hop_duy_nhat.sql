{{ config(tags=['dq_uniqueness'], meta={'dimension': 'uniqueness', 'description': 'Khóa kết hợp (kho, ma_bieu, bang, ky, ma_dong, cot, phien_ban) duy nhất trong bảng mart'}) }}
-- Mỗi tổ hợp (kho, ma_bieu, bang, ky, ma_dong, cot, phien_ban) chỉ một dòng; trả về các tổ hợp bị trùng
select kho, ma_bieu, bang, ky, ma_dong, cot, phien_ban, count(*) as so_dong
from {{ ref('mart_tien_do_bieu__so_lieu_da_duyet') }}
group by kho, ma_bieu, bang, ky, ma_dong, cot, phien_ban
having count(*) > 1
