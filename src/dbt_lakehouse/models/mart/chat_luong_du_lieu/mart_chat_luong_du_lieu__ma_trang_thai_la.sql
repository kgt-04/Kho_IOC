{{ config(alias='ma_trang_thai_la') }}
-- LỆCH MÃ: trạng thái ngoài danh mục. Mỗi dòng là một lỗi hoặc nhóm lỗi.
select * from {{ ref('dq_ma_trang_thai_la') }}
