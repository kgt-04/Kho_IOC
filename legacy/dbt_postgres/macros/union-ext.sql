{# Hợp nhất adapter của các nguồn ngoài (var ext_sources) cho 1 thực thể canonical.
   Chọn cột THEO TÊN theo danh sách `cols` của model canonical: UNION ALL ghép theo vị trí, nên nếu để `select *`
   thì adapter hoán đổi 2 cột cùng kiểu sẽ sai dữ liệu mà không báo lỗi. Thiếu/đổi tên cột -> lỗi "column does not exist". #}
{% macro union_ext(entity, cols) -%}
{% for s in var('ext_sources', []) %}
select {{ cols | join(', ') }} from {{ ref('ext_' ~ s ~ '__' ~ entity) }}
{% if not loop.last %}union all{% endif %}
{% endfor %}
{%- endmacro %}
