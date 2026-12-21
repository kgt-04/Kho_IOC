{#
  Gom mọi bảng raw cùng loại ("ext_analytics__<csdl>_<id8>__<bảng>") của các CSDL thành MỘT bảng silver.
  - Cột lấy theo từng bảng thật (adapter.get_columns_in_relation), bảng thiếu cột nào thì điền null: các CSDL cùng họ có
    thể lệch phiên bản cột mà không làm hỏng model.
  - Bỏ cột kỹ thuật (bắt đầu bằng "_") và cột cá nhân (var pii_tokens, khớp theo từng đoạn tên cột: "dien_thoai" khớp,
    "dien_thoai_ban" cũng khớp, "ten_thoai" thì không).
  - Thêm csdl_id (id8), csdl (tên rút gọn), nap_luc (thời điểm dựng).
  Chỉ gom các bảng raw ĐANG CÓ lúc chạy: chạy theo lô CSDL, incremental delete+insert theo csdl_id nên lô sau không đè lô trước.
#}
{% macro crawl_is_pii(col) -%}
  {%- set parts = col.split('_') -%}
  {%- set ns = namespace(hit=false) -%}
  {%- for tok in var('pii_tokens') -%}
    {%- set tp = tok.split('_') -%}
    {%- for i in range(0, parts | length - tp | length + 1) -%}
      {%- if parts[i:i + (tp | length)] == tp %}{% set ns.hit = true %}{% endif -%}
    {%- endfor -%}
  {%- endfor -%}
  {{ ns.hit }}
{%- endmacro %}

{% macro crawl_union(tbl) %}
  {%- set rels = [] -%}
  {%- set cols = [] -%}
  {%- set per = {} -%}
  {#- MỘT truy vấn information_schema lấy cả tên bảng raw lẫn cột (trước đây 1 truy vấn liệt kê + 1 lần get_columns_in_relation cho TỪNG bảng:
      hàng chục nghìn lần gọi mỗi lô) -#}
  {%- if execute -%}
    {%- set pat = 'ext\\_analytics\\_\\_%\\_\\_' ~ (tbl | replace('_', '\\_')) -%}
    {%- set found = run_query("select table_name, column_name from iceberg.information_schema.columns where table_schema = 'raw' and table_name like '" ~ pat ~ "' escape '\\' order by table_name, ordinal_position") -%}
    {%- for r in found.rows if r[0].split('__') | length == 3 and r[0].split('__')[2] == tbl and modules.re.search('_[0-9a-f]{8}$', r[0].split('__')[1]) -%}
      {%- if r[0] not in per -%}{% do rels.append(r[0]) %}{% do per.update({r[0]: []}) %}{%- endif -%}
      {%- do per[r[0]].append(r[1] | lower) -%}
    {%- endfor -%}
  {%- endif -%}
  {%- set dropped = [] -%}
  {%- set keep = {} -%}
  {%- for name in rels -%}
    {%- set have = [] -%}
    {%- for cn in per[name] -%}
      {%- if cn.startswith('_') -%}
      {%- elif crawl_is_pii(cn) | trim == 'True' -%}{% if cn not in dropped %}{% do dropped.append(cn) %}{% endif %}
      {%- else -%}{% do have.append(cn) %}{% if cn not in cols %}{% do cols.append(cn) %}{% endif %}
      {%- endif -%}
    {%- endfor -%}
    {%- do keep.update({name: have}) -%}
  {%- endfor -%}
  {%- if dropped %}{{ log('crawl ' ~ tbl ~ ': bỏ cột cá nhân ' ~ dropped | join(', '), info=True) }}{% endif -%}
  {%- if rels | length == 0 -%}
select cast(null as varchar) as csdl_id, cast(null as varchar) as csdl, cast(null as timestamp(6) with time zone) as nap_luc where false
  {%- else -%}
    {%- for name in rels %}
      {%- set part = name.split('__')[1] %}
select '{{ part[-8:] }}' as csdl_id, '{{ part[:-9] }}' as csdl,
  {%- for c in cols %}
  {% if c in keep[name] %}"{{ c }}"{% else %}cast(null as varchar){% endif %} as "{{ c }}",
  {%- endfor %}
  current_timestamp as nap_luc
from "iceberg"."raw"."{{ name }}"
      {%- if not loop.last %}
union all
      {%- endif %}
    {%- endfor %}
  {%- endif -%}
{% endmacro %}
