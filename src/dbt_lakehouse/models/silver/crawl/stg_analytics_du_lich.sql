{{ config(tags=['crawl']) }}
-- Tài nguyên du lịch (kết quả điều tra, tiếng Việt: địa hình, hang động, di sản...). Chỉ lấy phân loại và địa bàn.
select
    coalesce(dia_ban, 'Chưa rõ')                  as xa_phuong,
    coalesce(ten_kieu_tai_nguyen, 'Chưa phân loại') as kieu_tai_nguyen,
    coalesce(ten_kieu_di_san, 'Chưa phân loại')   as kieu_di_san
from {{ source('crawl_analytics', 'ext_sync__tai_nguyen_dl__tk_ketquadieutratainguyendulich') }}
where _deleted_at is null
