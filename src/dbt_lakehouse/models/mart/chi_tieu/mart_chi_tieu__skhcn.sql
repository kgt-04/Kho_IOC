{{ config(alias='skhcn') }}
-- Chỉ tiêu Sở KHCN
select * from {{ ref('fct_chi_tieu_skhcn') }}
