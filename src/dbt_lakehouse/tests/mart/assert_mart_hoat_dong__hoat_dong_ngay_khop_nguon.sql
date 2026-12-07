{{ config(tags=['dq_consistency'], meta={'dimension': 'consistency', 'description': 'Số dòng mart_hoat_dong__hoat_dong_ngay bằng fct_hoat_dong_nguoi_dung và không rỗng'}) }}
-- Mart là bản sao 1-1 của fct_hoat_dong_nguoi_dung: số dòng phải bằng nhau và không rỗng
select m.n as mart_rows, d.n as nguon_rows
from (select count(*) as n from {{ ref('mart_hoat_dong__hoat_dong_ngay') }}) m
cross join (select count(*) as n from {{ ref('fct_hoat_dong_nguoi_dung') }}) d
where m.n <> d.n or m.n = 0
