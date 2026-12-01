{{ config(alias='phan_anh') }}
-- Phản ánh hiện trường
select * from {{ ref('fct_phan_anh') }}
