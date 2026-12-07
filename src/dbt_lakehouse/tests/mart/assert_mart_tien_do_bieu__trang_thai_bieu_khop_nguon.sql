{{ config(tags=['dq_consistency'], meta={'dimension': 'consistency', 'description': 'Số dòng mart_tien_do_bieu__trang_thai_bieu bằng fct_trang_thai_bieu và không rỗng'}) }}
-- Mart là bản sao 1-1 của fct_trang_thai_bieu: số dòng phải bằng nhau và không rỗng
select m.n as mart_rows, d.n as nguon_rows
from (select count(*) as n from {{ ref('mart_tien_do_bieu__trang_thai_bieu') }}) m
cross join (select count(*) as n from {{ ref('fct_trang_thai_bieu') }}) d
where m.n <> d.n or m.n = 0
