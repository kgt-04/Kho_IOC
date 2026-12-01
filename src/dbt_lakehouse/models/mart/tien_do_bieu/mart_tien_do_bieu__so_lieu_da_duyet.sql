{{ config(alias='so_lieu_da_duyet') }}
-- Số liệu biểu đã duyệt dạng dài (tra cứu theo mã biểu + kỳ)
select * from {{ ref('fct_so_lieu_da_duyet') }}
