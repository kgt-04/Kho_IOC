{{ config(materialized='table') }}
{{ select_except(source('src_public', 'report_form_phien_ban'), []) }}
