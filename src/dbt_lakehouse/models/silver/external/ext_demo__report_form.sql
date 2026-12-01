-- Adapter nguồn "demo": forms.csv -> canonical stg_report_form. Chỉ ánh xạ, không nghiệp vụ.
select
    'demo:' || cast({{ md5_uuid("'demo|' || form_code") }} as varchar) as form_key,
    cast('demo' as varchar)                                       as kho,
    {{ md5_uuid("'demo|' || form_code") }}                        as form_id,
    form_code                                                     as ma_bieu,
    form_code                                                     as ma_hien_thi,
    form_name                                                     as ten_bieu,
    department_code                                               as ma_phong,
    department_name                                               as ten_phong,
    cast(null as varchar)                                         as ma_nhom,
    cast(null as varchar)                                         as ten_nhom,
    cast(null as varchar)                                         as don_vi_tinh,
    cast('file' as varchar)                                       as loai_bieu,
    case lower(period_type) when 'day' then 'ngay' when 'week' then 'tuan' when 'month' then 'thang'
                            when 'quarter' then 'quy' when 'year' then 'nam' else lower(period_type) end as loai_ky,
    cast(null as varchar)                                         as ky_goc,
    false                                                         as is_free,
    _row_number                                                   as sort_order,
    false                                                         as da_khoa,
    false                                                         as da_ngung,
    lower(replace(form_code, '-', '_'))                           as ten_bang_phang,
    cast(_loaded_at at time zone 'UTC' as timestamp(6))           as created_at_utc,
    cast(_loaded_at at time zone 'UTC' as timestamp(6))           as updated_at_utc
from {{ source('raw_ext', 'ext_demo__forms') }}
