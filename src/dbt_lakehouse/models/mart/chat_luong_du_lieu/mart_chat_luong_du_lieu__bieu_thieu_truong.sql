{{ config(alias='bieu_thieu_truong') }}
-- THIẾU: biểu thiếu mã, tên, phòng hoặc loại kỳ. Mỗi dòng là một lỗi hoặc nhóm lỗi.
select * from {{ ref('dq_bieu_thieu_truong') }}
