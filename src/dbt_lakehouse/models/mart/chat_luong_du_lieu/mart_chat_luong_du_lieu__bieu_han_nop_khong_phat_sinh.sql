{{ config(alias='bieu_han_nop_khong_phat_sinh') }}
-- THIẾU: biểu có hạn nộp nhưng không phát sinh tờ khai. Mỗi dòng là một lỗi hoặc nhóm lỗi.
select * from {{ ref('dq_bieu_han_nop_khong_phat_sinh') }}
