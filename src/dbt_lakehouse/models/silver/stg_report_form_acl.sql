-- Quyền truy cập từng biểu theo người dùng (ai được làm gì trên biểu nào, đến khi nào).
select id as acl_id, kho, form_code as ma_bieu, user_name, quyen, cap_them, het_han_utc, created_at_utc
from {{ ref('raw_public__report_form_acl') }}
