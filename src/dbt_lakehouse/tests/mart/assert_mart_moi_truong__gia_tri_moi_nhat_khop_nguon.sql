{{ config(tags=['dq_consistency'], meta={'dimension': 'consistency', 'description': 'Số dòng mart_moi_truong__gia_tri_moi_nhat bằng số tổ hợp (ma_tram, ma_chi_so) của fct_iot_measurements'}) }}
-- Mart giữ 1 dòng / (trạm, chỉ số): số dòng phải bằng số tổ hợp riêng biệt ở fct_iot_measurements
select m.n as mart_rows, d.n as nguon_rows
from (select count(*) as n from {{ ref('mart_moi_truong__gia_tri_moi_nhat') }}) m
cross join (select count(*) as n from (select distinct ma_tram, ma_chi_so from {{ ref('fct_iot_measurements') }})) d
where m.n <> d.n or m.n = 0
