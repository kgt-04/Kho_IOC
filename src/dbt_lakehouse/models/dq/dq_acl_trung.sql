{{ config(alias='acl_trung') }}
-- TRÙNG: cùng một quyền (kho, biểu, người dùng, quyền) được cấp nhiều lần. Mỗi dòng là một nhóm trùng.
select kho, ma_bieu, user_name, quyen, count(*) as so_ban_ghi,
       array_join(array_agg(cast(acl_id as varchar)), ', ') as cac_acl_id
from {{ ref('stg_report_form_acl') }}
group by kho, ma_bieu, user_name, quyen
having count(*) > 1
