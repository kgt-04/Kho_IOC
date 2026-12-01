{{ config(alias='sheet_da_duyet_thieu_so_lieu') }}
-- Tờ khai đã duyệt thiếu số liệu phẳng
select * from {{ ref('dq_sheet_da_duyet_thieu_so_lieu') }}
