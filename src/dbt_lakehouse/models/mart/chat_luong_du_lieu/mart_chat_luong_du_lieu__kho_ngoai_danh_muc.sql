{{ config(alias='kho_ngoai_danh_muc') }}
-- LỆCH MÃ: mã kho/đơn vị ngoài danh mục kho đã khai báo. Mỗi dòng là một lỗi hoặc nhóm lỗi.
select * from {{ ref('dq_kho_ngoai_danh_muc') }}
