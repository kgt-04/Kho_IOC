{{ config(alias='sheet_trung_khoa') }}
-- TRÙNG: tờ khai bị nhân đôi, theo sheet_key hoặc theo (biểu, kỳ). Mỗi dòng là một nhóm trùng.
select 'trung_sheet_key' as kieu_trung, max(kho) as kho, sheet_key as khoa, count(*) as so_ban_ghi
from {{ ref('stg_report_sheet') }}
group by sheet_key
having count(*) > 1
union all
select 'trung_bieu_ky', max(kho), form_key || '|' || ky, count(*)
from {{ ref('stg_report_sheet') }}
group by form_key, ky
having count(*) > 1
