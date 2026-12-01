{{ config(alias='so_lieu_phang_trung_o') }}
-- Cùng (kho, bảng, kỳ, ma_dong, cột) >1 lần = có các dòng GIỐNG HỆT nhau trong bảng phẳng.
select kho, bang, ky, ma_dong, cot, count(*) as so_ban_ghi
from {{ ref('stg_bieu_so_lieu') }}
group by 1, 2, 3, 4, 5
having count(*) > 1
