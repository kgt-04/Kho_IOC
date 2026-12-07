{{ config(tags=['dq_consistency'], meta={'dimension': 'consistency', 'description': 'Tổng so_lan_do của mart_moi_truong__theo_gio bằng số dòng fct_iot_measurements'}) }}
-- Mart tổng hợp: tổng so_lan_do phải bằng số dòng fct_iot_measurements (không mất/thừa dòng khi gộp)
select m.n as mart_tong, d.n as nguon_rows
from (select coalesce(sum(so_lan_do), 0) as n from {{ ref('mart_moi_truong__theo_gio') }}) m
cross join (select count(*) as n from {{ ref('fct_iot_measurements') }}) d
where m.n <> d.n or m.n = 0
