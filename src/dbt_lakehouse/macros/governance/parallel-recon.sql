{#
  Đối chiếu SONG SONG lakehouse (iceberg.dwh/dq/silver) với DWH Postgres cũ (catalog legacy_dwh) — pha 05–08.
  Không dùng chữ ký checksum vì kiểu khác nhau giữa 2 hệ (decimal scale, timestamp precision, uuid vs text);
  thay bằng: số dòng + các TỔNG NGHIỆP VỤ tính bằng CÙNG biểu thức trên cả hai phía.
  Ghi vào gov.recon_result (layer = 'parallel'). Chạy: dbt run-operation parallel_recon
#}
{% macro parallel_recon() %}
  {%- set D = "cast(round(sum(cast(%s as decimal(38,6))), 4) as varchar)" -%}
  {%- set pairs = [
    ('dwh.fct_trang_thai_bieu', 'gold.fct_trang_thai_bieu',
       ["count_if(da_duyet)", "count(distinct sheet_key)", "count_if(bi_tra_lai)", D | format("round(gio_tu_trinh_den_duyet, 3)")]),
    ('dwh.dim_bieu', 'gold.dim_bieu', ["count_if(has_bang_phang)", "count(distinct form_key)", "count_if(da_khoa)"]),
    ('dwh.fct_so_lieu_da_duyet', 'gold.fct_so_lieu_da_duyet',
       ["count(distinct ma_dong)", "count(nhan_cot)", D | format("gia_tri_so"), "count(distinct ky)"]),
    ('dwh.dim_don_vi', 'gold.dim_don_vi', ["max(cap)", "count(distinct duong_dan)"]),
    ('dwh.dim_nguoi_dung', 'gold.dim_nguoi_dung', ["count(don_vi_chinh_id)", "count_if(da_xoa)"]),
    ('dwh.dim_ky', 'gold.dim_ky', ["count(ngay)", "min(ky)", "max(ky)"]),
    ('dwh.fct_chi_tieu_tinh_uy', 'gold.fct_chi_tieu_tinh_uy', ["count(gia_tri)", D | format("gia_tri"), D | format("ty_le_dat_ke_hoach_pct")]),
    ('dwh.fct_chi_tieu_skhcn', 'gold.fct_chi_tieu_skhcn', [D | format("so_duyet"), "count(distinct ky_ma)"]),
    ('dwh.fct_tai_san_cong', 'gold.fct_tai_san_cong', [D | format("nguyen_gia"), D | format("gia_tri_con_lai")]),
    ('dwh.fct_nhiem_vu', 'gold.fct_nhiem_vu', ["count_if(qua_han)", "count_if(hoan_thanh_tre)"]),
    ('dwh.fct_phan_anh', 'gold.fct_phan_anh', ["count_if(xu_ly_tre)", D | format("round(gio_xu_ly, 3)")]),
    ('dwh.fct_tien_do_de_an_xhcn', 'gold.fct_tien_do_de_an_xhcn', ["count(ten_nhiem_vu)", "count(ten_tieu_chi)", "sum(pct)"]),
    ('dwh.fct_hoat_dong_nguoi_dung', 'gold.fct_hoat_dong_nguoi_dung', ["sum(so_luot)", "sum(so_nguoi_dung)"]),
    ('dq.ket_qua_tong_hop', 'gold.dq_ket_qua_tong_hop',
       ["array_join(array_agg(kiem_tra || '=' || cast(so_dong_loi as varchar) || '/' || cast(tong_dong as varchar) order by kiem_tra), ',')"]),
    ('dq.acl_mo_coi', 'gold.dq_acl_mo_coi', ["count(distinct acl_id)"]),
    ('dq.han_nop_mo_coi', 'gold.dq_han_nop_mo_coi', ["count(distinct han_nop_id)"]),
    ('dq.sheet_da_duyet_thieu_so_lieu', 'gold.dq_sheet_da_duyet_thieu_so_lieu', ["count(distinct sheet_key)"]),
    ('dq.sheet_thieu_trang_thai', 'gold.dq_sheet_thieu_trang_thai', ["count(*)"]),
    ('dq.so_lieu_phang_trung_o', 'gold.dq_so_lieu_phang_trung_o', ["count(*)"]),
    ('silver.stg_report_sheet', 'silver.stg_report_sheet', ["count_if(trang_thai = 'da_duyet')", "count(distinct kho)"]),
    ('silver.stg_bieu_so_lieu', 'silver.stg_bieu_so_lieu', [D | format("gia_tri_so"), "count(distinct bang)"]),
  ] -%}
  {%- set ns = namespace(ok=0, fail=0) -%}
  {%- for new, old, measures in pairs -%}
    {#- chữ ký nghiệp vụ = "số dòng | tổng 1 | tổng 2 | ..." (mọi biểu thức ép về varchar) -#}
    {%- set parts = ["cast(count(*) as varchar)"] -%}
    {%- for x in measures %}{% do parts.append("coalesce(cast(" ~ x ~ " as varchar), '<null>')") %}{% endfor -%}
    {%- set m = "array_join(array[" ~ parts | join(", ") ~ "], ' | ')" -%}
    {%- set sql -%}
      insert into {{ target.database }}.gov.recon_result
      with s as (select count(*) as n, {{ m }} as sig from legacy_dwh.{{ old }}),
           t as (select count(*) as n, {{ m }} as sig from {{ target.database }}.{{ new }})
      select '{{ invocation_id }}', current_timestamp, 'parallel', '{{ target.database }}.{{ new }}', 'legacy_dwh.{{ old }}',
             s.n, t.n, s.sig, t.sig, cast(null as bigint), cast(null as bigint),
             case when s.n = t.n and s.sig = t.sig then 'OK' else 'FAIL' end, cast(null as varchar)
      from s cross join t
    {%- endset -%}
    {% do run_query(sql) %}
  {%- endfor -%}
  {%- set r = run_query("select status, target_table, src_rows, tgt_rows, src_sig, tgt_sig from " ~ target.database
      ~ ".gov.recon_result where run_id = '" ~ invocation_id ~ "' order by status, target_table") -%}
  {%- for row in r.rows -%}
    {{ log(row[0] ~ "  " ~ row[1] ~ "  rows " ~ row[2] ~ "/" ~ row[3] ~ ("" if row[0] == 'OK' else "  OLD[" ~ row[4] ~ "] NEW[" ~ row[5] ~ "]"), info=True) }}
  {%- endfor -%}
{% endmacro %}
