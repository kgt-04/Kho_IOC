-- Adapter nguồn "demo": danh mục biểu (từ forms.csv) -> canonical stg_bieu_danh_muc.
select 'demo'::text as kho, lower(replace(form_code, '-', '_'))::text as ten_bang, form_code::text as ma_bieu,
       form_name::text as ten_bieu, department_code::text as ma_phong,
       (case lower(period_type) when 'day' then 'ngay' when 'week' then 'tuan' when 'month' then 'thang'
                                when 'quarter' then 'quy' when 'year' then 'nam' else lower(period_type) end)::text as loai_ky,
       null::text as ky_goc
from {{ source('raw_ext', 'ext_demo__forms') }}
