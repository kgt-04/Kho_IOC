{{ config(alias='acl_mo_coi') }}
-- ACL trỏ tới biểu không tồn tại ở kho tương ứng (đối chiếu với report_form của cả 6 engine).
select a.acl_id, a.kho, a.ma_bieu, a.user_name, a.quyen, a.created_at_utc
from {{ ref('stg_report_form_acl') }} a
left join {{ ref('dim_bieu') }} b on b.kho = a.kho and b.ma_bieu = a.ma_bieu
where b.form_key is null
