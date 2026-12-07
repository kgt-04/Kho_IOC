{{ config(tags=['dq_consistency'], meta={'dimension': 'consistency', 'description': 'Số dòng mart_tien_do_bieu__danh_sach_bieu bằng dim_bieu và không rỗng'}) }}
-- Mart là bản sao 1-1 của dim_bieu: số dòng phải bằng nhau và không rỗng
select m.n as mart_rows, d.n as nguon_rows
from (select count(*) as n from {{ ref('mart_tien_do_bieu__danh_sach_bieu') }}) m
cross join (select count(*) as n from {{ ref('dim_bieu') }}) d
where m.n <> d.n or m.n = 0
