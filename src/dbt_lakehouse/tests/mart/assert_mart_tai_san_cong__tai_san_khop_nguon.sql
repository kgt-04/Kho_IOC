{{ config(tags=['dq_consistency'], meta={'dimension': 'consistency', 'description': 'Số dòng mart_tai_san_cong__tai_san bằng fct_tai_san_cong và không rỗng'}) }}
-- Mart là bản sao 1-1 của fct_tai_san_cong: số dòng phải bằng nhau và không rỗng
select m.n as mart_rows, d.n as nguon_rows
from (select count(*) as n from {{ ref('mart_tai_san_cong__tai_san') }}) m
cross join (select count(*) as n from {{ ref('fct_tai_san_cong') }}) d
where m.n <> d.n or m.n = 0
