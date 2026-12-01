{# Unpivot MỌI bảng biểu phẳng của 1 kho (liệt kê ở ioc_<kho>_bieu._bieu) thành dạng dài:
   1 dòng = 1 ô (kho, bảng, kỳ, ma_dong, cột, giá trị). ma_dong = md5 nội dung dòng gốc để ghép lại dòng. Dùng to_jsonb nên không cần biết trước
   tên cột (tên cột phẳng sinh tự động, dài, có hash). Cột hệ thống được tách riêng. #}
{% macro bieu_so_lieu_long(kho) %}
  {%- set src = 'src_ioc_' ~ kho ~ '_bieu' -%}
  {%- set sys_cols = "ARRAY['ky','thu_tu_dong','loai_dong','cap','phien_ban','duyet_boi','duyet_luc','ngay_nhap_lieu','ngay_so_lieu']" -%}
  {%- if execute -%}
    {%- set bang_list = run_query('select bang from ' ~ src ~ '._bieu order by bang') -%}
    {%- for row in bang_list.rows %}
select
    '{{ kho }}'::text                                  as kho,
    '{{ row[0] }}'::text                               as bang,
    j ->> 'ky'                                         as ky,
    md5(s.j::text)                                     as ma_dong,   -- định danh dòng (bảng gộp có thu_tu_dong=0)
    (j ->> 'thu_tu_dong')::int                         as thu_tu_dong,
    j ->> 'loai_dong'                                  as loai_dong,
    (j ->> 'cap')::int                                 as cap,
    (j ->> 'phien_ban')::int                           as phien_ban,
    j ->> 'duyet_boi'                                  as duyet_boi,
    (j ->> 'duyet_luc')::timestamp                     as duyet_luc,
    (j ->> 'ngay_nhap_lieu')::date                     as ngay_nhap_lieu,
    (j ->> 'ngay_so_lieu')::date                       as ngay_so_lieu,
    kv.key                                             as cot,
    kv.value #>> '{}'                                  as gia_tri_chu,
    case when jsonb_typeof(kv.value) = 'number' then (kv.value #>> '{}')::numeric end as gia_tri_so
from (select to_jsonb(t) as j from {{ src }}."{{ row[0] }}" t) s
cross join lateral jsonb_each(s.j - {{ sys_cols }}::text[]) kv
where jsonb_typeof(kv.value) <> 'null'
      {%- if not loop.last %}
union all
      {%- endif -%}
    {%- endfor -%}
  {%- else -%}
select null::text as kho, null::text as bang, null::text as ky, null::text as ma_dong, null::int as thu_tu_dong, null::text as loai_dong,
       null::int as cap, null::int as phien_ban, null::text as duyet_boi, null::timestamp as duyet_luc,
       null::date as ngay_nhap_lieu, null::date as ngay_so_lieu, null::text as cot, null::text as gia_tri_chu,
       null::numeric as gia_tri_so where false
  {%- endif -%}
{% endmacro %}
