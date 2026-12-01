{{ config(alias='sheet_da_duyet_thieu_so_lieu') }}
-- Tờ khai ĐÃ DUYỆT nhưng biểu phẳng không có số liệu của kỳ đó (làm phẳng chưa chạy/chạy trễ, hoặc chưa có bảng phẳng).
with phang as (
    select distinct kho, bang, ky from {{ ref('stg_bieu_so_lieu') }}
)
select s.sheet_key, s.kho, b.ma_bieu, b.ten_bieu, s.ky, s.approved_at_utc,
       b.has_bang_phang,
       case when not coalesce(b.has_bang_phang, false) then 'bieu_chua_co_bang_phang'
            else 'thieu_so_lieu_ky' end as nguyen_nhan
from {{ ref('stg_report_sheet') }} s
join {{ ref('dim_bieu') }} b on b.form_key = s.form_key
left join phang p on p.kho = s.kho and p.bang = b.ten_bang_phang and p.ky = s.ky
where s.trang_thai = 'da_duyet' and p.bang is null
