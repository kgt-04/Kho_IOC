{{ config(tags=['dq_consistency'], meta={'dimension': 'consistency', 'description': 'Số dòng mart_tien_do_bieu__so_lieu_da_duyet bằng fct_so_lieu_da_duyet và không rỗng'}) }}
-- Mart là bản sao 1-1 của fct_so_lieu_da_duyet: số dòng phải bằng nhau và không rỗng
select m.n as mart_rows, d.n as nguon_rows
from (select count(*) as n from {{ ref('mart_tien_do_bieu__so_lieu_da_duyet') }}) m
cross join (select count(*) as n from {{ ref('fct_so_lieu_da_duyet') }}) d
where m.n <> d.n or m.n = 0
