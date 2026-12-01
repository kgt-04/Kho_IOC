{{ config(alias='do_phu_bang_phang') }}
-- Độ phủ bảng phẳng theo kho
select kho, count(*) as tong_bieu, count_if(has_bang_phang) as so_bieu_co_bang_phang,
       round(100.0 * count_if(has_bang_phang) / count(*), 1) as pct
from {{ ref('dim_bieu') }}
group by kho
