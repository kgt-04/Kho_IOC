{{ config(materialized='table') }}
{{ select_except(source('src_public', 'dl_chi_tieu'), []) }}
