-- Cùng (kho, bảng, kỳ, ma_dong, cột) xuất hiện >1 lần = có các dòng GIỐNG HỆT nhau trong bảng phẳng
-- (ma_dong là hash cả dòng nên bảng gộp nhiều đơn vị không bị báo nhầm).
select kho, bang, ky, ma_dong, cot, count(*) as so_ban_ghi
from {{ ref('stg_bieu_so_lieu') }}
group by 1, 2, 3, 4, 5
having count(*) > 1
