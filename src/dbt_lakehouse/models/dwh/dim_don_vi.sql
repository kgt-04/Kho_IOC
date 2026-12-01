-- Cây đơn vị/phòng ban + đường dẫn + cấp. Loại đơn vị đã xóa mềm.
with recursive cay (org_unit_id, ten_don_vi, ma_don_vi, parent_id, sort_order, cap, duong_dan) as (
    select org_unit_id, ten_don_vi, ma_don_vi, parent_id, sort_order, 1, cast(ten_don_vi as varchar)
    from {{ ref('stg_org_unit') }}
    where parent_id is null and not da_xoa
  union all
    select c.org_unit_id, c.ten_don_vi, c.ma_don_vi, c.parent_id, c.sort_order, p.cap + 1,
           p.duong_dan || ' > ' || c.ten_don_vi
    from {{ ref('stg_org_unit') }} c
    join cay p on c.parent_id = p.org_unit_id
    where not c.da_xoa
)
select org_unit_id, ten_don_vi, ma_don_vi, parent_id, cap, duong_dan, sort_order from cay
