-- Adapter nguồn "demo": danh mục biểu (từ forms.csv) -> canonical stg_bieu_danh_muc.
select cast('demo' as varchar) as kho, lower(replace(form_code, '-', '_')) as ten_bang, form_code as ma_bieu,
       form_name as ten_bieu, department_code as ma_phong,
       case lower(period_type) when 'day' then 'ngay' when 'week' then 'tuan' when 'month' then 'thang'
                               when 'quarter' then 'quy' when 'year' then 'nam' else lower(period_type) end as loai_ky,
       cast(null as varchar) as ky_goc
from {{ source('raw_ext', 'ext_demo__forms') }}
