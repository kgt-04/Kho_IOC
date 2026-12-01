{#
  Unpivot MỌI bảng biểu phẳng của 1 kho (liệt kê ở ioc_<kho>_bieu._bieu) thành dạng dài, CHẠY TRÊN POSTGRES NGUỒN
  qua pass-through của Trino (TABLE(src_ioc.system.query(...))) — tái dùng nguyên SQL to_jsonb/jsonb_each,
  ma_dong = md5(nội dung dòng) giống hệt bản DWH Postgres để đối chiếu song song.
  Trả về biểu thức FROM (dùng cho cả model lẫn reconcile).
#}
{% macro bieu_passthrough_from(kho) -%}
  {%- set sch = 'ioc_' ~ kho ~ '_bieu' -%}
  {%- if not execute -%}{{ return("(select 1 as _parse_stub)") }}{%- endif -%}
  {%- set tables = run_query('select bang from src_ioc.' ~ sch ~ '."_bieu" order by bang').columns[0].values() -%}
  {%- set sys_cols = "ARRAY['ky','thu_tu_dong','loai_dong','cap','phien_ban','duyet_boi','duyet_luc','ngay_nhap_lieu','ngay_so_lieu']::text[]" -%}
  {%- set pg -%}
{%- for b in tables -%}
select '{{ kho }}'::text as kho, '{{ b }}'::text as bang, s.j ->> 'ky' as ky, md5(s.j::text) as ma_dong,
 (s.j ->> 'thu_tu_dong')::int as thu_tu_dong, s.j ->> 'loai_dong' as loai_dong, (s.j ->> 'cap')::int as cap,
 (s.j ->> 'phien_ban')::int as phien_ban, s.j ->> 'duyet_boi' as duyet_boi, (s.j ->> 'duyet_luc')::timestamp as duyet_luc,
 (s.j ->> 'ngay_nhap_lieu')::date as ngay_nhap_lieu, (s.j ->> 'ngay_so_lieu')::date as ngay_so_lieu,
 kv.key as cot, kv.value #>> '{}' as gia_tri_chu,
 case when jsonb_typeof(kv.value) = 'number' then (kv.value #>> '{}')::numeric(38,10) end as gia_tri_so
from (select to_jsonb(t) as j from {{ sch }}."{{ b }}" t) s
cross join lateral jsonb_each(s.j - {{ sys_cols }}) kv
where jsonb_typeof(kv.value) <> 'null'
{% if not loop.last %} union all {% endif %}
{%- endfor -%}
  {%- endset -%}
TABLE(src_ioc.system.query(query => '{{ pg | replace("'", "''") }}'))
{%- endmacro %}
