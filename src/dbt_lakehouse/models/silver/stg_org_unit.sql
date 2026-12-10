-- Cây đơn vị tổ chức: đổi tên cột sang tiếng Việt, đổi mốc xóa mềm thành cờ da_xoa.
select id as org_unit_id, tenant_id, name as ten_don_vi, code as ma_don_vi, parent_id, sort_order,
       (deleted_at_utc is not null) as da_xoa
from {{ ref('raw_public__org_unit') }}
