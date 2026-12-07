{{ config(tags=['dq_consistency'], meta={'dimension': 'consistency', 'description': 'Số dòng mart_dieu_hanh__phan_anh bằng fct_phan_anh và không rỗng'}) }}
-- Mart phản ánh phải đủ dòng như dwh.fct_phan_anh và không rỗng (với wap: kiểm tra bản audit trước khi công bố)
select m.n as mart_rows, d.n as dwh_rows
from (select count(*) as n from {{ ref('mart_dieu_hanh__phan_anh') }}) m
cross join (select count(*) as n from {{ ref('fct_phan_anh') }}) d
where m.n <> d.n or m.n = 0
