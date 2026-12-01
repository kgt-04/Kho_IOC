-- SPIKE: kiểm tra dbt contract (enforced) trên Trino với một phần cột canonical
select
    cast('stc:' || cast(id as varchar) as varchar)   as form_key,
    cast('stc' as varchar)                            as kho,
    cast(code as varchar)                             as ma_bieu,
    cast(name as varchar)                             as ten_bieu,
    cast(sort_order as integer)                       as sort_order,
    (locked_at_utc is not null)                       as da_khoa,
    cast(created_at_utc as timestamp(6))              as created_at_utc
from {{ ref('raw_public__report_form') }}
