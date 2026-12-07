{{ config(tags=['dq_consistency'], meta={'dimension': 'consistency', 'description': 'Số dòng mart_dieu_hanh__nhiem_vu bằng fct_nhiem_vu và không rỗng'}) }}
-- Mart là bản sao 1-1 của fct_nhiem_vu: số dòng phải bằng nhau và không rỗng
select m.n as mart_rows, d.n as nguon_rows
from (select count(*) as n from {{ ref('mart_dieu_hanh__nhiem_vu') }}) m
cross join (select count(*) as n from {{ ref('fct_nhiem_vu') }}) d
where m.n <> d.n or m.n = 0
