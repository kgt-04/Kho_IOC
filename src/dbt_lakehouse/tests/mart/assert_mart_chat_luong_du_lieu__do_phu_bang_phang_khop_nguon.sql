{{ config(tags=['dq_consistency'], meta={'dimension': 'consistency', 'description': 'Tổng tong_bieu của mart_chat_luong_du_lieu__do_phu_bang_phang bằng số dòng dim_bieu'}) }}
-- Mart tổng hợp: tổng tong_bieu phải bằng số dòng dim_bieu (không mất/thừa dòng khi gộp)
select m.n as mart_tong, d.n as nguon_rows
from (select coalesce(sum(tong_bieu), 0) as n from {{ ref('mart_chat_luong_du_lieu__do_phu_bang_phang') }}) m
cross join (select count(*) as n from {{ ref('dim_bieu') }}) d
where m.n <> d.n or m.n = 0
