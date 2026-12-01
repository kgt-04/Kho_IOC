-- Người dùng (đã loại mật khẩu, email, SĐT, CCCD ở raw). Không có ngày sinh.
select
    "Id"                  as user_id,
    tenant_id,
    "UserName"            as user_name,
    display_name,
    title                 as chuc_danh_hien_thi,
    gender                as gioi_tinh,
    employee_id           as ma_can_bo,
    external_ref,
    permission_group_code as ma_nhom_quyen,
    status                as trang_thai_code,
    must_change_password,
    (deleted_at_utc is not null) as da_xoa,
    deleted_at_utc
from {{ ref('raw_public__aspnetusers') }}
