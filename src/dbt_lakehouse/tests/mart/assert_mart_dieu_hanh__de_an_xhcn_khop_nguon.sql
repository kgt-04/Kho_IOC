{{ config(tags=['dq_consistency'], meta={'dimension': 'consistency', 'description': 'Số dòng mart_dieu_hanh__de_an_xhcn bằng fct_tien_do_de_an_xhcn và không rỗng'}) }}
-- Mart là bản sao 1-1 của fct_tien_do_de_an_xhcn: số dòng phải bằng nhau và không rỗng
select m.n as mart_rows, d.n as nguon_rows
from (select count(*) as n from {{ ref('mart_dieu_hanh__de_an_xhcn') }}) m
cross join (select count(*) as n from {{ ref('fct_tien_do_de_an_xhcn') }}) d
where m.n <> d.n or m.n = 0
