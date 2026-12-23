{{ config(tags=['crawl']) }}
-- Trạm BTS (CSDL Mở). Ngày kiểm định nhập lẫn 2 định dạng (dd/mm/yyyy và yyyy-mm-dd hh:mm:ss) nên thử cả hai.
select
    ma_tram,
    coalesce(xa_phuong, 'Chưa rõ')                                       as xa_phuong,
    coalesce(don_vi_quan_ly, 'Chưa rõ')                                  as don_vi_quan_ly,
    cong_nghe_4g = 'Có'                                                  as co_4g,
    cong_nghe_5g = 'Có'                                                  as co_5g,
    try_cast(do_cao_cot_m as double)                                     as do_cao_cot_m,
    coalesce(try_cast(try(date_parse(ngay_het_han_giay_kiem_dinh, '%d/%m/%Y')) as date),
             try_cast(try(date_parse(substr(ngay_het_han_giay_kiem_dinh, 1, 10), '%Y-%m-%d')) as date)) as ngay_het_han_kiem_dinh
from {{ source('crawl_analytics', 'ext_sync__bts_mo__tbl_mo_trambts') }}
where _deleted_at is null
