-- Adapter nguồn "demo": values.xlsx -> canonical stg_bieu_so_lieu (dạng dài).
-- Canonical là số liệu ĐÃ DUYỆT, nên chỉ lấy ô của tờ khai có trạng thái approved.
select
    'demo'::text                                                       as kho,
    lower(replace(v.form_code, '-', '_'))::text                        as bang,
    ('D' || v.period)::text                                            as ky,
    md5(v.form_code || '|' || v.period || '|' || v.row_no)::text       as ma_dong,
    v.row_no::integer                                                  as thu_tu_dong,
    'data'::text                                                       as loai_dong,
    1::integer                                                         as cap,
    1::integer                                                         as phien_ban,
    nullif(s.approved_by, '')::text                                    as duyet_boi,
    nullif(s.approved_at, '')::timestamp                               as duyet_luc,
    null::date                                                         as ngay_nhap_lieu,
    v.period::date                                                     as ngay_so_lieu,
    v.column_key::text                                                 as cot,
    nullif(v.value, '')::text                                          as gia_tri_chu,
    (case when v.value ~ '^-?[0-9]+(\.[0-9]+)?$' then v.value::numeric end) as gia_tri_so,
    nullif(v.column_label, '')::text                                   as nhan_cot
from {{ source('raw_ext', 'ext_demo__values') }} v
join {{ source('raw_ext', 'ext_demo__sheets') }} s
  on s.form_code = v.form_code and s.period = v.period and lower(s.status) = 'approved'
where nullif(v.value, '') is not null
