{{ config(tags=['dq_uniqueness'], meta={'dimension': 'uniqueness', 'description': 'Khóa kết hợp (ma_tram, ma_chi_so) duy nhất trong bảng mart'}) }}
-- Mỗi tổ hợp (ma_tram, ma_chi_so) chỉ một dòng; trả về các tổ hợp bị trùng
select ma_tram, ma_chi_so, count(*) as so_dong
from {{ ref('mart_moi_truong__gia_tri_moi_nhat') }}
group by ma_tram, ma_chi_so
having count(*) > 1
