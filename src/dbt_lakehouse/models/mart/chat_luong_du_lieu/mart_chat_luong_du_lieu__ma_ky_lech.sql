{{ config(alias='ma_ky_lech') }}
-- LỆCH MÃ: mã kỳ sai quy ước hoặc lệch loại kỳ của biểu. Mỗi dòng là một lỗi hoặc nhóm lỗi.
select * from {{ ref('dq_ma_ky_lech') }}
