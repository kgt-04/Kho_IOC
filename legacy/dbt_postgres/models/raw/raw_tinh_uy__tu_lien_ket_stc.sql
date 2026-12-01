{{ config(materialized='table') }}
{{ select_except(source('src_tinh_uy', 'tu_lien_ket_stc'), []) }}
