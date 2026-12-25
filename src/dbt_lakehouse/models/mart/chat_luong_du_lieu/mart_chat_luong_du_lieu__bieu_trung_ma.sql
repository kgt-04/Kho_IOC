{{ config(alias='bieu_trung_ma') }}
-- TRÙNG: định nghĩa biểu bị nhân đôi theo (kho, mã biểu) hoặc form_key. Mỗi dòng là một lỗi hoặc nhóm lỗi.
select * from {{ ref('dq_bieu_trung_ma') }}
