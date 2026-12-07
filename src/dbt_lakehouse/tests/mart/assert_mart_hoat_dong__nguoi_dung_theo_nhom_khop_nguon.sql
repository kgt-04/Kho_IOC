{{ config(tags=['dq_consistency'], meta={'dimension': 'consistency', 'description': 'Tổng so_nguoi_dung của mart_hoat_dong__nguoi_dung_theo_nhom bằng số dòng dim_nguoi_dung'}) }}
-- Mart tổng hợp: tổng so_nguoi_dung phải bằng số dòng dim_nguoi_dung (không mất/thừa dòng khi gộp)
select m.n as mart_tong, d.n as nguon_rows
from (select coalesce(sum(so_nguoi_dung), 0) as n from {{ ref('mart_hoat_dong__nguoi_dung_theo_nhom') }}) m
cross join (select count(*) as n from {{ ref('dim_nguoi_dung') }}) d
where m.n <> d.n or m.n = 0
