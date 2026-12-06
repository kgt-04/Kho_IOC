{#
  Đối chiếu một chặng (nguồn -> bảng vừa tạo) bằng CÙNG engine Trino, ghi vào gov.recon_result.
  Dùng làm post_hook của model:  post_hook="{{ reconcile(source('x','y'), ['id']) }}"
    1. Số dòng nguồn = đích
    2. Chữ ký toàn bảng: xxhash64(ghép checksum() từng cột) — không phụ thuộc thứ tự dòng
    3. So mẫu: K khóa ngẫu nhiên, so hash cả dòng giữa nguồn và đích
  Cột so sánh = cột của bảng đích trừ cột kỹ thuật (_loaded_at, _run_id, _op).
  src_from: relation hoặc biểu thức FROM bất kỳ (vd TABLE(src_ioc.system.query(...))).
#}
{% macro reconcile(src_from, key=[], layer='raw', sample_k=50, src_label=none, tgt=none) %}
  {#- dryrun: không ghi vào nhật ký đối chiếu thật #}
  {%- if not execute or var('dryrun', false) -%}{{ return('select 1') }}{%- endif -%}
  {%- set tgt = tgt or this -%}
  {%- set tech = ['_loaded_at', '_run_id', '_op'] -%}
  {%- set cols = adapter.get_columns_in_relation(tgt) | rejectattr('name', 'in', tech) | list -%}
  {#- Kiểu cột phía nguồn có thể khác đích (vd json -> varchar ở raw): lấy cột nguồn theo tên nếu nguồn là relation #}
  {%- set src_cols = cols -%}
  {%- if src_from is not string and src_from.identifier is defined -%}
    {%- set by_name = {} -%}
    {%- for c in adapter.get_columns_in_relation(src_from) %}{% do by_name.update({c.name | lower: c}) %}{% endfor -%}
    {%- set src_cols = [] -%}
    {%- for c in cols %}{% do src_cols.append(by_name.get(c.name | lower, c)) %}{% endfor -%}
  {%- endif -%}
  {%- set db = target.database -%}
  {%- set label = (src_label or (src_from | string)) | replace("'", "''") -%}
  {%- set keys = key | map('string') | list -%}
insert into {{ db }}.gov.recon_result
with s as (select count(*) as n, {{ gov_table_sig(src_cols) }} as sig from {{ src_from }}),
     t as (select count(*) as n, {{ gov_table_sig(cols) }} as sig from {{ tgt }})
{%- if keys %},
     {#- Mẫu TẤT ĐỊNH trong 1 truy vấn (Trino tính lại CTE ở mỗi tham chiếu, rand() sẽ cho 2 mẫu khác nhau);
         thay đổi giữa các lần chạy nhờ ghép invocation_id vào hàm băm. #}
     k as (select {{ keys | join(', ') }} from {{ tgt }}
           order by xxhash64(to_utf8(concat_ws('|', {% for c in keys %}cast({{ c }} as varchar), {% endfor %}'{{ invocation_id }}')))
           limit {{ sample_k }}),
     sh as (select {{ keys | join(', ') }}, {{ gov_row_sig(src_cols) }} as h
            from {{ src_from }} join k using ({{ keys | join(', ') }})),
     th as (select {{ keys | join(', ') }}, {{ gov_row_sig(cols) }} as h
            from {{ tgt }} join k using ({{ keys | join(', ') }})),
     m as (select count(*) as matched from sh join th on
            {% for c in keys %}sh.{{ c }} = th.{{ c }} and {% endfor %}sh.h = th.h),
     kc as (select count(*) as n from k)
{%- endif %}
select '{{ invocation_id }}', current_timestamp, '{{ layer }}', '{{ tgt }}', '{{ label }}',
       s.n, t.n, s.sig, t.sig,
       {% if keys %}kc.n, m.matched{% else %}cast(null as bigint), cast(null as bigint){% endif %},
       case when s.n = t.n and s.sig = t.sig {% if keys %}and m.matched = kc.n{% endif %}
            then 'OK' else 'FAIL' end,
       cast(null as varchar)
from s cross join t {% if keys %}cross join m cross join kc{% endif %}
{% endmacro %}

{# Biểu thức chuẩn hóa 1 cột để băm (json/varbinary cần chuyển đổi) #}
{% macro gov_col_expr(c, for_row=false) -%}
  {%- set q = adapter.quote(c.name) -%}
  {%- set dt = c.dtype | lower -%}
  {%- if dt.startswith('json') -%}json_format({{ q }})
  {%- elif dt.startswith('varbinary') -%}{{ 'to_hex(' ~ q ~ ')' if for_row else q }}
  {%- elif for_row -%}cast({{ q }} as varchar)
  {%- else -%}{{ q }}{%- endif -%}
{%- endmacro %}

{% macro gov_table_sig(cols) -%}
to_hex(xxhash64(concat({% for c in cols %}coalesce(checksum({{ gov_col_expr(c) }}), X'00'){{ ', ' if not loop.last }}{% endfor %})))
{%- endmacro %}

{#- Băm từng cột rồi ghép các mã 8 byte (tránh giới hạn độ dài chuỗi khi cột rất lớn, vd JSON mẫu biểu) #}
{% macro gov_row_sig(cols) -%}
to_hex(xxhash64(concat({% for c in cols %}xxhash64(to_utf8(coalesce({{ gov_col_expr(c, true) }}, '<null>'))){{ ', ' if not loop.last }}{% endfor %})))
{%- endmacro %}

{# Đối chiếu độc lập (không cần nạp lại) — dùng tay hoặc từ Dagster asset check:
   dbt run-operation recon_adhoc --args '{src: src_ioc.public.org_unit, tgt: iceberg.raw.public__org_unit, key: [id]}' #}
{% macro recon_adhoc(src, tgt, key=[], layer='raw', sample_k=50) %}
  {%- set p = tgt.split('.') -%}
  {%- set rel = api.Relation.create(database=p[0], schema=p[1], identifier=p[2]) -%}
  {% do run_query(reconcile(src, key, layer, sample_k, src, rel)) %}
  {%- set r = run_query("select status, src_rows, tgt_rows, src_sig = tgt_sig, sample_k, sample_match from " ~ target.database
        ~ ".gov.recon_result where run_id = '" ~ invocation_id ~ "' order by checked_at desc limit 1") -%}
  {{ log("RECON " ~ tgt ~ ": " ~ r.rows[0] | list, info=True) }}
{% endmacro %}
