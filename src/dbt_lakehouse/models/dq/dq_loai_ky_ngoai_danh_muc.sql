{{ config(alias='loai_ky_ngoai_danh_muc') }}
-- LỆCH MÃ: loại kỳ của biểu ngoài danh mục chuẩn (ngay, thang, quy, nam; chữ thường). Mỗi dòng là một biểu.
select form_key, kho, ma_bieu, loai_ky,
       case when lower(loai_ky) in ('ngay', 'thang', 'quy', 'nam') then 'sai_chu_hoa_thuong' else 'ma_la' end as nguyen_nhan
from {{ ref('dim_bieu') }}
where loai_ky is null or loai_ky not in ('ngay', 'thang', 'quy', 'nam')
