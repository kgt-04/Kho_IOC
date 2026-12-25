{{ config(alias='kho_ngoai_danh_muc') }}
-- LỆCH MÃ: mã kho/đơn vị cung cấp không thuộc danh mục kho đã khai báo (biến kho_bieu và ext_sources trong dbt_project).
-- Mỗi dòng là một (bảng, kho) lạ kèm số dòng bị ảnh hưởng.
{% set kho_hop_le = var('kho_bieu') + var('ext_sources', []) %}
{% set in_list %}({% for k in kho_hop_le %}'{{ k }}'{% if not loop.last %}, {% endif %}{% endfor %}){% endset %}
{% set nguon = [('stg_report_sheet', 'stg_report_sheet'), ('stg_report_form', 'stg_report_form'),
                ('stg_report_han_nop', 'stg_report_han_nop'), ('stg_report_form_acl', 'stg_report_form_acl'),
                ('stg_bieu_so_lieu', 'stg_bieu_so_lieu')] %}
{% for ten, model in nguon %}
select cast('{{ ten }}' as varchar) as bang, kho, count(*) as so_dong
from {{ ref(model) }}
where kho is null or kho not in {{ in_list }}
group by kho
{% if not loop.last %}union all{% endif %}
{% endfor %}
