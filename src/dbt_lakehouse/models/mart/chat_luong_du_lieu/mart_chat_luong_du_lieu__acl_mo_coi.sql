{{ config(alias='acl_mo_coi') }}
-- ACL trỏ tới biểu không tồn tại
select * from {{ ref('dq_acl_mo_coi') }}
