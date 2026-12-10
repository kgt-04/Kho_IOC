-- Người dùng thuộc đơn vị nào, kèm tên chức vụ và chức danh (nối hai danh mục).
select u.id as user_org_unit_id, u.user_id, u.org_unit_id, u.position_id, p.name as ten_chuc_vu,
       u.title_id, t.name as ten_chuc_danh, u.is_primary, (u.deleted_at_utc is not null) as da_xoa
from {{ ref('raw_public__user_org_unit') }} u
left join {{ ref('raw_public__org_position') }} p on p.id = u.position_id
left join {{ ref('raw_public__org_title') }}    t on t.id = u.title_id
