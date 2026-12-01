{{ config(alias='nhiem_vu') }}
-- Nhiệm vụ điều hành
select * from {{ ref('fct_nhiem_vu') }}
