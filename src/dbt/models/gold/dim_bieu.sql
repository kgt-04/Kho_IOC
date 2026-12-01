-- Biểu của mọi kho; has_bang_phang = đã có bảng số liệu phẳng đã duyệt ở ioc_<kho>_bieu.
select f.form_key, f.kho, f.ma_bieu, f.ma_hien_thi, f.ten_bieu, f.ma_phong, f.ten_phong, f.ma_nhom, f.ten_nhom,
       f.loai_ky, f.da_khoa, f.da_ngung, f.ten_bang_phang,
       (d.ten_bang is not null) as has_bang_phang
from {{ ref('stg_report_form') }} f
left join {{ ref('stg_bieu_danh_muc') }} d on d.kho = f.kho and d.ten_bang = f.ten_bang_phang
