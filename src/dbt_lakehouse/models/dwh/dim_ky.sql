-- Kỳ báo cáo (chủ yếu theo ngày: D2026-10-18) từ tờ khai và số liệu phẳng.
with ky as (
    select distinct ky from {{ ref('stg_report_sheet') }}
    union
    select distinct ky from {{ ref('stg_bieu_so_lieu') }} where ky is not null
)
select ky,
       case when regexp_like(ky, '^D[0-9]{4}-[0-9]{2}-[0-9]{2}$') then date(substr(ky, 2)) end as ngay,
       substr(ky, 1, 1) as loai_ky_code,
       case when regexp_like(ky, '^D[0-9]{4}-') then cast(substr(ky, 2, 4) as integer) end as nam,
       case when regexp_like(ky, '^D[0-9]{4}-[0-9]{2}-') then cast(substr(ky, 7, 2) as integer) end as thang
from ky
