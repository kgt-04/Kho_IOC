-- Số liệu biểu phẳng đã duyệt, dạng dài (1 dòng = 1 ô) kèm nhãn cột & tên biểu. Dùng cho dashboard.
select
    l.kho, d.ma_bieu, d.ten_bieu, l.bang, l.ky, l.ngay_so_lieu,
    l.ma_dong, l.thu_tu_dong, l.loai_dong, l.cap,
    l.cot, coalesce(c.nhan, l.nhan_cot) as nhan_cot, c.thu_tu as thu_tu_cot,
    l.gia_tri_so, l.gia_tri_chu,
    l.phien_ban, l.duyet_boi, l.duyet_luc
from {{ ref('stg_bieu_so_lieu') }} l
left join {{ ref('stg_bieu_danh_muc') }} d on d.kho = l.kho and d.ten_bang = l.bang
left join {{ ref('raw_bieu_cot') }} c on c.kho = l.kho and c.bang = l.bang and c.cot = l.cot
