-- Adapter nguồn "demo": values.xlsx -> canonical stg_bieu_so_lieu (dạng dài).
-- Canonical là số liệu ĐÃ DUYỆT, nên chỉ lấy ô của tờ khai có trạng thái approved.
select
    cast('demo' as varchar)                                            as kho,
    lower(replace(v.form_code, '-', '_'))                              as bang,
    'D' || v.period                                                    as ky,
    {{ md5_hex("v.form_code || '|' || v.period || '|' || v.row_no") }} as ma_dong,
    cast(v.row_no as integer)                                          as thu_tu_dong,
    cast('data' as varchar)                                            as loai_dong,
    1                                                                  as cap,
    1                                                                  as phien_ban,
    nullif(s.approved_by, '')                                          as duyet_boi,
    cast(nullif(s.approved_at, '') as timestamp(6))                    as duyet_luc,
    cast(null as date)                                                 as ngay_nhap_lieu,
    date(v.period)                                                     as ngay_so_lieu,
    v.column_key                                                       as cot,
    nullif(v.value, '')                                                as gia_tri_chu,
    case when regexp_like(v.value, '^-?[0-9]+(\.[0-9]+)?$') then cast(v.value as decimal(38,10)) end as gia_tri_so,
    nullif(v.column_label, '')                                         as nhan_cot
from {{ source('raw_ext', 'ext_demo__values') }} v
join {{ source('raw_ext', 'ext_demo__sheets') }} s
  on s.form_code = v.form_code and s.period = v.period and lower(s.status) = 'approved'
where nullif(v.value, '') is not null
