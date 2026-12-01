-- Adapter nguồn "demo": sheets.csv -> canonical stg_report_sheet. Trạng thái nguồn -> trạng thái chuẩn.
select
    'demo:' || cast({{ md5_uuid("'demo|' || form_code || '|' || period") }} as varchar) as sheet_key,
    'demo:' || cast({{ md5_uuid("'demo|' || form_code") }} as varchar)                  as form_key,
    cast('demo' as varchar)                                       as kho,
    {{ md5_uuid("'demo|' || form_code || '|' || period") }}       as sheet_id,
    {{ md5_uuid("'demo|' || form_code") }}                        as form_id,
    'D' || period                                                 as ky,
    date(period)                                                  as ngay_ky,
    -- trạng thái lạ giữ nguyên chữ thường để test accepted_values bắt được
    case lower(status) when 'draft' then 'nhap' when 'submitted' then 'cho_duyet'
                       when 'approved' then 'da_duyet' when 'returned' then 'tra_lai'
                       else lower(status) end                     as trang_thai,
    cast(null as integer)                                         as current_version,
    cast(null as integer)                                         as submitted_version,
    cast(null as integer)                                         as approved_version,
    cast(nullif(submitted_at, '') as timestamp(6))                as submitted_at_utc,
    nullif(submitted_by, '')                                      as submitted_by,
    cast(null as varchar)                                         as submitted_to,
    cast(nullif(approved_at, '') as timestamp(6))                 as approved_at_utc,
    nullif(approved_by, '')                                       as approved_by,
    cast(null as timestamp(6))                                    as returned_at_utc,
    cast(null as varchar)                                         as returned_by,
    cast(null as timestamp(6))                                    as changed_at_utc,
    cast(null as varchar)                                         as changed_by,
    cast('file' as varchar)                                       as nguon_tao,
    cast(_loaded_at at time zone 'UTC' as timestamp(6))           as created_at_utc,
    cast(_loaded_at at time zone 'UTC' as timestamp(6))           as updated_at_utc
from {{ source('raw_ext', 'ext_demo__sheets') }}
