{{ config(alias='tai_san') }}
-- Tài sản công
select * from {{ ref('fct_tai_san_cong') }}
