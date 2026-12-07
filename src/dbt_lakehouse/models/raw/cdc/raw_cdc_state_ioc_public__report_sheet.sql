{#- Bật bằng var cdc_enabled (dbt_project.yml). Chạy riêng: dbt run -s tag:cdc -#}
{{ config(alias='cdc_state_ioc_public__report_sheet', materialized='incremental', incremental_strategy='merge',
          unique_key='id', on_schema_change='append_new_columns', tags=['cdc'],
          enabled=var('cdc_enabled', false),
          post_hook="delete from {{ this }} where _op = 'd'") }}
{{ cdc_current_state('report_sheet') }}
