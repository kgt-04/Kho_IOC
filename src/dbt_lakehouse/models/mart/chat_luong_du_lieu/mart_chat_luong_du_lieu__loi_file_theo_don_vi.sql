{{ config(alias='loi_file_theo_don_vi') }}
-- Lỗi chất lượng file nguồn ngoài gom theo đơn vị cung cấp, loại lỗi và mức độ (reject = file bị từ chối, warn = đã nạp nhưng cần sửa)
select
    source                                            as nguon,
    coalesce(nullif(unit_code, ''), 'KHONG-RO-DON-VI') as ma_don_vi,
    max(nullif(unit_name, ''))                        as ten_don_vi,
    entity                                            as thuc_the,
    file                                              as tep,
    rule                                              as loai_loi,
    severity                                          as muc_do,
    count(*)                                          as so_loi,
    max(found_at)                                     as ghi_nhan_luc
from {{ source('gov', 'dq_violation') }}
group by source, coalesce(nullif(unit_code, ''), 'KHONG-RO-DON-VI'), entity, file, rule, severity