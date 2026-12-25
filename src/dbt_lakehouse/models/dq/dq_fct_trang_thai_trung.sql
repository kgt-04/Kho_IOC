{{ config(alias='fct_trang_thai_trung') }}
-- TRÙNG: bảng fact tiến độ phải 1 dòng / tờ khai; sheet_key lặp là join với dim_bieu bị nhân dòng.
select sheet_key, max(kho) as kho, count(*) as so_ban_ghi
from {{ ref('fct_trang_thai_bieu') }}
group by sheet_key
having count(*) > 1
