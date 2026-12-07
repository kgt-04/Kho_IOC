{{ config(tags=['dq_uniqueness'], meta={'dimension': 'uniqueness', 'description': 'Khóa kết hợp (ma_tram, ma_chi_so, gio_utc) duy nhất trong bảng mart'}) }}
-- Mỗi tổ hợp (ma_tram, ma_chi_so, gio_utc) chỉ một dòng; trả về các tổ hợp bị trùng
select ma_tram, ma_chi_so, gio_utc, count(*) as so_dong
from {{ ref('mart_moi_truong__theo_gio') }}
group by ma_tram, ma_chi_so, gio_utc
having count(*) > 1
