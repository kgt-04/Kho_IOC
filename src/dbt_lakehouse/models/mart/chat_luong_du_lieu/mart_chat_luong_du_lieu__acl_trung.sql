{{ config(alias='acl_trung') }}
-- TRÙNG: quyền truy cập cấp lặp. Mỗi dòng là một lỗi hoặc nhóm lỗi.
select * from {{ ref('dq_acl_trung') }}
