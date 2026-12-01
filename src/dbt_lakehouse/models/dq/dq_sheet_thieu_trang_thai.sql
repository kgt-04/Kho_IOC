{{ config(alias='sheet_thieu_trang_thai') }}
-- Tờ khai tạo qua API nhưng không có trạng thái (bình thường chỉ sheet seed mới NULL).
select sheet_key, kho, form_key, ky, nguon_tao, updated_at_utc
from {{ ref('stg_report_sheet') }}
where trang_thai = 'chua_phat_sinh' and nguon_tao <> 'seed'
