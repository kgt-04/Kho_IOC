{{ config(alias='bieu_trung_ma') }}
-- TRÙNG: định nghĩa biểu bị nhân đôi, theo (kho, mã biểu) hoặc theo khóa form_key. Mỗi dòng là một nhóm trùng.
select 'trung_ma_bieu' as kieu_trung, kho, ma_bieu as khoa, count(*) as so_ban_ghi,
       array_join(array_agg(form_key), ', ') as cac_form_key
from {{ ref('dim_bieu') }}
group by kho, ma_bieu
having count(*) > 1
union all
select 'trung_form_key', max(kho), form_key, count(*), form_key
from {{ ref('dim_bieu') }}
group by form_key
having count(*) > 1
