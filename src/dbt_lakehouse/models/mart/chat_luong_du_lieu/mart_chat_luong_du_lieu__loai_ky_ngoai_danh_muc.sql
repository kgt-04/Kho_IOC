{{ config(alias='loai_ky_ngoai_danh_muc') }}
-- LỆCH MÃ: loại kỳ của biểu ngoài danh mục. Mỗi dòng là một lỗi hoặc nhóm lỗi.
select * from {{ ref('dq_loai_ky_ngoai_danh_muc') }}
