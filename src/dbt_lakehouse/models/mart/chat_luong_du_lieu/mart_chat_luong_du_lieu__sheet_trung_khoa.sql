{{ config(alias='sheet_trung_khoa') }}
-- TRÙNG: tờ khai bị nhân đôi theo sheet_key hoặc (biểu, kỳ). Mỗi dòng là một lỗi hoặc nhóm lỗi.
select * from {{ ref('dq_sheet_trung_khoa') }}
