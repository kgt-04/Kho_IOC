{{ config(tags=['dq_consistency'], meta={'dimension': 'consistency', 'description': 'Số dòng mart_chat_luong_du_lieu__sheet_da_duyet_thieu_so_lieu bằng dq_sheet_da_duyet_thieu_so_lieu và không rỗng'}) }}
-- Mart là bản sao 1-1 của dq_sheet_da_duyet_thieu_so_lieu: số dòng phải bằng nhau và không rỗng
select m.n as mart_rows, d.n as nguon_rows
from (select count(*) as n from {{ ref('mart_chat_luong_du_lieu__sheet_da_duyet_thieu_so_lieu') }}) m
cross join (select count(*) as n from {{ ref('dq_sheet_da_duyet_thieu_so_lieu') }}) d
where m.n <> d.n or m.n = 0
