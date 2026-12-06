{#
  Nạp raw tăng dần (phân loại bảng: scripts/tools/lakehouse-raw-load-modes.json; model do generator sinh).
  Nạp lại toàn bộ: --full-refresh hoặc --vars '{full_refresh: true}'.
#}

{#- Phần WHERE nối sau select_except: chỉ lấy dòng thay đổi khi chạy incremental.
    watermark: khóa có cặp (khóa, mốc) nguồn khác đích -> gồm dòng mới, dòng sửa và dòng chèn lùi ngày;
               nguồn chỉ phải đọc 2 cột để tìm ra, rồi mới đọc đủ cột cho các khóa đó.
    append:    mốc >= max(mốc đích) - append_lookback_days (literal để đẩy lọc xuống Postgres), bỏ khóa đã có. #}
{% macro raw_delta_filter(src, key, wm, mode) -%}
{%- if execute and is_incremental() %}
  {%- if mode == 'watermark' %}
where {{ key }} in (
    select {{ key }} from (
        select {{ key }}, {{ wm }} from {{ src }}
        except
        select {{ key }}, {{ wm }} from {{ this }}
    ) as thay_doi)
  {%- else %}
    {%- set days = var('append_lookback_days', 3) | int %}
    {%- set since = run_query("select cast(max(" ~ wm ~ ") - interval '" ~ days ~ "' day as varchar) from " ~ this).columns[0].values()[0] %}
    {%- if since is not none %}
where {{ wm }} >= timestamp '{{ since }}'
  and {{ key }} not in (select {{ key }} from {{ this }} where {{ wm }} >= timestamp '{{ since }}')
    {%- endif %}
  {%- endif %}
{%- endif %}
{%- endmacro %}

{# post_hook của bảng watermark: đối soát khóa, xóa dòng đã bị xóa cứng ở nguồn #}
{% macro raw_delete_missing_keys(src, key) -%}
delete from {{ this }} where {{ key }} not in (select {{ key }} from {{ src }})
{%- endmacro %}

{# post_hook đối chiếu bảng tăng dần. Hằng ngày mức nhẹ (số dòng + max mốc, note='light');
   --vars '{recon_mode: full}' (hằng tuần) = checksum toàn bảng + so mẫu như bảng full. #}
{% macro reconcile_incremental(src, key, wm) -%}
{%- if not execute or var('dryrun', false) -%}{{ return('select 1') }}{%- endif -%}
{%- if var('recon_mode', 'light') == 'full' -%}{{ return(reconcile(src, [key])) }}{%- endif -%}
insert into {{ target.database }}.gov.recon_result
with s as (select count(*) as n, 'max_{{ wm }}=' || coalesce(cast(max({{ wm }}) as varchar), '<null>') as sig from {{ src }}),
     t as (select count(*) as n, 'max_{{ wm }}=' || coalesce(cast(max({{ wm }}) as varchar), '<null>') as sig from {{ this }})
select '{{ invocation_id }}', current_timestamp, 'raw', '{{ this }}', '{{ src }}',
       s.n, t.n, s.sig, t.sig, cast(null as bigint), cast(null as bigint),
       case when s.n = t.n and s.sig = t.sig then 'OK' else 'FAIL' end, 'light'
from s cross join t
{%- endmacro %}
