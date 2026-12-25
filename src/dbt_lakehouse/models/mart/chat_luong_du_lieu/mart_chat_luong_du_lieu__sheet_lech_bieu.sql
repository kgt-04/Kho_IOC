{{ config(alias='sheet_lech_bieu') }}
-- LỆCH MÃ: tờ khai trỏ tới biểu không có trong danh mục. Mỗi dòng là một lỗi hoặc nhóm lỗi.
select * from {{ ref('dq_sheet_lech_bieu') }}
