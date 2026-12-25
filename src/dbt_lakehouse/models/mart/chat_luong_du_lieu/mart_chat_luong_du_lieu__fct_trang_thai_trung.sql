{{ config(alias='fct_trang_thai_trung') }}
-- TRÙNG: fact tiến độ không còn 1 dòng / tờ khai. Mỗi dòng là một lỗi hoặc nhóm lỗi.
select * from {{ ref('dq_fct_trang_thai_trung') }}
