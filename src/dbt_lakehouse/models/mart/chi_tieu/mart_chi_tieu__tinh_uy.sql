{{ config(alias='tinh_uy') }}
-- Chỉ tiêu Tỉnh ủy: kế hoạch vs thực hiện
select * from {{ ref('fct_chi_tieu_tinh_uy') }}
