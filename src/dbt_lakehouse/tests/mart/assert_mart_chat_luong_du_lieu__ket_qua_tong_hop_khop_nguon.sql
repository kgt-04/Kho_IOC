{{ config(tags=['dq_consistency'], meta={'dimension': 'consistency', 'description': 'Số dòng mart_chat_luong_du_lieu__ket_qua_tong_hop bằng dq_ket_qua_tong_hop và không rỗng'}) }}
-- Mart là bản sao 1-1 của dq_ket_qua_tong_hop: số dòng phải bằng nhau và không rỗng
select m.n as mart_rows, d.n as nguon_rows
from (select count(*) as n from {{ ref('mart_chat_luong_du_lieu__ket_qua_tong_hop') }}) m
cross join (select count(*) as n from {{ ref('dq_ket_qua_tong_hop') }}) d
where m.n <> d.n or m.n = 0
