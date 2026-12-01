-- SPIKE: kiểm tra CTE đệ quy trên Trino (cây đơn vị); mốc bản Postgres: 51 dòng
with recursive cay (org_unit_id, ten_don_vi, parent_id, cap, duong_dan) as (
    select id, name, parent_id, 1, cast(name as varchar)
    from {{ ref('raw_public__org_unit') }}
    where parent_id is null and deleted_at_utc is null
  union all
    select c.id, c.name, c.parent_id, p.cap + 1, p.duong_dan || ' > ' || c.name
    from {{ ref('raw_public__org_unit') }} c
    join cay p on c.parent_id = p.org_unit_id
    where c.deleted_at_utc is null
)
select * from cay
