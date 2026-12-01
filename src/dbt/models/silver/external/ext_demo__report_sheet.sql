-- Adapter nguồn "demo": sheets.csv -> canonical stg_report_sheet. Trạng thái nguồn -> trạng thái chuẩn.
select
    ('demo:' || md5('demo|' || form_code || '|' || period)::uuid::text)::text as sheet_key,
    ('demo:' || md5('demo|' || form_code)::uuid::text)::text                  as form_key,
    'demo'::text                                                              as kho,
    md5('demo|' || form_code || '|' || period)::uuid                          as sheet_id,
    md5('demo|' || form_code)::uuid                                           as form_id,
    ('D' || period)::text                                                     as ky,
    period::date                                                              as ngay_ky,
    -- trạng thái lạ giữ nguyên chữ thường để test accepted_values bắt được
    (case lower(status) when 'draft' then 'nhap' when 'submitted' then 'cho_duyet'
                        when 'approved' then 'da_duyet' when 'returned' then 'tra_lai'
                        else lower(status) end)::text                         as trang_thai,
    null::integer                                                             as current_version,
    null::integer                                                             as submitted_version,
    null::integer                                                             as approved_version,
    nullif(submitted_at, '')::timestamp                                       as submitted_at_utc,
    nullif(submitted_by, '')::text                                            as submitted_by,
    null::text                                                                as submitted_to,
    nullif(approved_at, '')::timestamp                                        as approved_at_utc,
    nullif(approved_by, '')::text                                             as approved_by,
    null::timestamp                                                           as returned_at_utc,
    null::text                                                                as returned_by,
    null::timestamp                                                           as changed_at_utc,
    null::text                                                                as changed_by,
    'file'::text                                                              as nguon_tao,
    (_loaded_at at time zone 'UTC')::timestamp                                as created_at_utc,
    (_loaded_at at time zone 'UTC')::timestamp                                as updated_at_utc
from {{ source('raw_ext', 'ext_demo__sheets') }}
