{{ config(alias='trang_thai_bieu') }}
-- Tiến độ nhập/trình/duyệt: 1 dòng / tờ khai
select * from {{ ref('fct_trang_thai_bieu') }}
