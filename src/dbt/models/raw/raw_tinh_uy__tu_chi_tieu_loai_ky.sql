{{ config(materialized='table') }}
{{ select_except(source('src_tinh_uy', 'tu_chi_tieu_loai_ky'), []) }}
