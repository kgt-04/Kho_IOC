-- Adapter nguồn "demo": forms.csv -> canonical stg_report_form. Chỉ ánh xạ, không nghiệp vụ.
select
    ('demo:' || md5('demo|' || form_code)::uuid::text)::text  as form_key,
    'demo'::text                                              as kho,
    md5('demo|' || form_code)::uuid                           as form_id,
    form_code::text                                           as ma_bieu,
    form_code::text                                           as ma_hien_thi,
    form_name::text                                           as ten_bieu,
    department_code::text                                     as ma_phong,
    department_name::text                                     as ten_phong,
    null::text                                                as ma_nhom,
    null::text                                                as ten_nhom,
    null::text                                                as don_vi_tinh,
    'file'::text                                              as loai_bieu,
    (case lower(period_type) when 'day' then 'ngay' when 'week' then 'tuan' when 'month' then 'thang'
                             when 'quarter' then 'quy' when 'year' then 'nam' else lower(period_type) end)::text as loai_ky,
    null::text                                                as ky_goc,
    false                                                     as is_free,
    _row_number::integer                                      as sort_order,
    false                                                     as da_khoa,
    false                                                     as da_ngung,
    lower(replace(form_code, '-', '_'))::text                 as ten_bang_phang,
    (_loaded_at at time zone 'UTC')::timestamp                as created_at_utc,
    (_loaded_at at time zone 'UTC')::timestamp                as updated_at_utc
from {{ source('raw_ext', 'ext_demo__forms') }}
