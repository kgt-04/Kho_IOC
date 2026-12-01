{{ config(alias='ket_qua_tong_hop') }}
-- 1 dòng / kiểm tra DQ
select * from {{ ref('dq_ket_qua_tong_hop') }}
