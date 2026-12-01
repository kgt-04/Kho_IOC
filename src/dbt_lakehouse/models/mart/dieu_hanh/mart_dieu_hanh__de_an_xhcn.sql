{{ config(alias='de_an_xhcn') }}
-- Tiến độ Đề án XHCN
select * from {{ ref('fct_tien_do_de_an_xhcn') }}
