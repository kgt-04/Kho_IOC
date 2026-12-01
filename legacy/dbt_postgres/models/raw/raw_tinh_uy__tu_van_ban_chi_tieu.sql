{{ config(materialized='table') }}
{{ select_except(source('src_tinh_uy', 'tu_van_ban_chi_tieu'), []) }}
