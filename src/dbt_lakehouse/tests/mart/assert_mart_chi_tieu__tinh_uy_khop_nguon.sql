{{ config(tags=['dq_consistency'], meta={'dimension': 'consistency', 'description': 'Số dòng mart_chi_tieu__tinh_uy bằng fct_chi_tieu_tinh_uy và không rỗng'}) }}
-- Mart là bản sao 1-1 của fct_chi_tieu_tinh_uy: số dòng phải bằng nhau và không rỗng
select m.n as mart_rows, d.n as nguon_rows
from (select count(*) as n from {{ ref('mart_chi_tieu__tinh_uy') }}) m
cross join (select count(*) as n from {{ ref('fct_chi_tieu_tinh_uy') }}) d
where m.n <> d.n or m.n = 0
