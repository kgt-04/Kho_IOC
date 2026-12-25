{{ config(alias='loi_file_chi_tiet') }}
-- Từng dòng lỗi của file nguồn ngoài (giá trị ở cột cá nhân đã che ***), để đơn vị cung cấp biết sửa dòng nào
select
    source                                            as nguon,
    coalesce(nullif(unit_code, ''), 'KHONG-RO-DON-VI') as ma_don_vi,
    nullif(unit_name, '')                             as ten_don_vi,
    entity                                            as thuc_the,
    file                                              as tep,
    line_no                                           as dong,
    column_name                                       as cot,
    value                                             as gia_tri,
    rule                                              as loai_loi,
    severity                                          as muc_do,
    detail                                            as mo_ta,
    found_at                                          as ghi_nhan_luc
from {{ source('gov', 'dq_violation') }}