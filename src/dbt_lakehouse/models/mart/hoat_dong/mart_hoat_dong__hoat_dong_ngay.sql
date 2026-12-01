{{ config(alias='hoat_dong_ngay') }}
-- Hoạt động theo ngày × hành động
select * from {{ ref('fct_hoat_dong_nguoi_dung') }}
