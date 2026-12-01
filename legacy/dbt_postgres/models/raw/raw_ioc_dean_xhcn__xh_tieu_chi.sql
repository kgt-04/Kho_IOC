{{ config(materialized='table') }}
{{ select_except(source('src_ioc_dean_xhcn', 'xh_tieu_chi'), []) }}
