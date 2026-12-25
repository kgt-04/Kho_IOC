{{ config(alias='sheet_thieu_truong') }}
-- THIẾU: tờ khai thiếu trường theo trạng thái. Mỗi dòng là một lỗi hoặc nhóm lỗi.
select * from {{ ref('dq_sheet_thieu_truong') }}
