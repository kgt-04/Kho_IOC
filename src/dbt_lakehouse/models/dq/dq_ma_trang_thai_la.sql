{{ config(alias='ma_trang_thai_la') }}
-- LỆCH MÃ: trạng thái tờ khai ngoài danh mục chuẩn (nhap, cho_duyet, da_duyet, tra_lai, chua_phat_sinh).
select sheet_key, kho, form_key, ky, trang_thai, nguon_tao
from {{ ref('stg_report_sheet') }}
where trang_thai is null or trang_thai not in ('nhap', 'cho_duyet', 'da_duyet', 'tra_lai', 'chua_phat_sinh')
