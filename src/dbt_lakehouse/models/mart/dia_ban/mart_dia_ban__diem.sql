{{ config(alias='diem', tags=['crawl']) }}
-- Lớp điểm tọa độ WGS84 (vĩ độ, kinh độ) của trạm BTS, cửa hàng xăng dầu, cầu, tài nguyên du lịch, điểm nguy cơ sạt lở. Không có điểm từng cơ sở thực phẩm.
select loai, ten, xa_phuong, thuoc_tinh, vi_do, kinh_do
from {{ ref('stg_dia_ban_diem') }}
