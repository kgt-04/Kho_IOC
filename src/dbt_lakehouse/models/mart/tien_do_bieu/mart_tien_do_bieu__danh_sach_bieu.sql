{{ config(alias='danh_sach_bieu') }}
-- Danh sách biểu và tình trạng bảng phẳng
select * from {{ ref('dim_bieu') }}
