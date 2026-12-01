{{ config(alias='han_nop_mo_coi') }}
-- Hạn nộp trỏ tới biểu không tồn tại
select * from {{ ref('dq_han_nop_mo_coi') }}
