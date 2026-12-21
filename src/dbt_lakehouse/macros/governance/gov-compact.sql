{#
  Gọn bảng nhật ký gov khi quá nhiều snapshot. Lý do: mỗi lần ghi (mỗi task dbt, mỗi post-hook đối chiếu) tạo 1 snapshot,
  và MỖI commit sao chép lại cả tệp metadata chứa toàn bộ snapshot, nên dung lượng tăng theo bình phương
  (đo 03-07/12/2026: run_log + recon_result = 8,8 GB cho ~5.700 dòng). expire_snapshots bị chặn bởi min-retention 7 ngày
  của Trino nên không đủ: dựng lại bảng (CTAS -> drop -> rename) giữ nguyên dòng, bỏ lịch sử snapshot.
    dbt run-operation gov_compact --args '{snapshots_over: 300}'
  CHỈ chạy khi KHÔNG có pipeline dbt nào đang ghi (dòng ghi giữa CTAS và drop sẽ mất): DAG iceberg_maintenance giữ cả 2 slot pool dbt_heavy nên không chạy chồng task dbt nào. Gọi từ DAG iceberg_maintenance 03:30.
#}
{% macro gov_compact(snapshots_over=300, tables=['run_log', 'recon_result', 'ingest_log']) %}
  {%- set db = target.database -%}
  {%- for t in tables -%}
    {%- set n = run_query("select count(*) from " ~ db ~ '.gov."' ~ t ~ '$snapshots"').columns[0].values()[0] -%}
    {%- if n > snapshots_over -%}
      {%- set before = run_query("select count(*) from " ~ db ~ ".gov." ~ t).columns[0].values()[0] -%}
      {% do run_query("drop table if exists " ~ db ~ ".gov." ~ t ~ "_moi") %}
      {% do run_query("create table " ~ db ~ ".gov." ~ t ~ "_moi as select * from " ~ db ~ ".gov." ~ t) %}
      {%- set after = run_query("select count(*) from " ~ db ~ ".gov." ~ t ~ "_moi").columns[0].values()[0] -%}
      {%- if before == after and after > 0 -%}
        {% do run_query("drop table " ~ db ~ ".gov." ~ t) %}
        {#- Một tiến trình dbt khác có thể tạo lại bảng rỗng ngay sau drop (gov_setup): rename sẽ lỗi TABLE_ALREADY_EXISTS và để lịch sử
            lạc ở _moi (đã xảy ra 21/12/2026). Khi đó chèn _moi vào bảng đã có rồi xóa _moi, không mất dòng nào. -#}
        {%- set back = run_query("select count(*) from " ~ db ~ ".information_schema.tables where table_schema = 'gov' and table_name = '" ~ t ~ "'").columns[0].values()[0] -%}
        {%- if back > 0 -%}
          {% do run_query("insert into " ~ db ~ ".gov." ~ t ~ " select * from " ~ db ~ ".gov." ~ t ~ "_moi") %}
          {% do run_query("drop table " ~ db ~ ".gov." ~ t ~ "_moi") %}
          {{ log("gov." ~ t ~ ": bảng bị tạo lại giữa chừng, đã gộp " ~ after ~ " dòng vào bảng mới", info=True) }}
        {%- else -%}
          {% do run_query("alter table " ~ db ~ ".gov." ~ t ~ "_moi rename to " ~ t) %}
          {{ log("gov." ~ t ~ ": " ~ n ~ " snapshot -> 1, giữ " ~ after ~ " dòng", info=True) }}
        {%- endif -%}
      {%- else -%}
        {% do run_query("drop table if exists " ~ db ~ ".gov." ~ t ~ "_moi") %}
        {{ log("gov." ~ t ~ ": số dòng lệch (" ~ before ~ " vs " ~ after ~ "), bỏ qua, không đổi bảng gốc", info=True) }}
      {%- endif -%}
    {%- else -%}
      {{ log("gov." ~ t ~ ": " ~ n ~ " snapshot, chưa cần gọn", info=True) }}
    {%- endif -%}
  {%- endfor -%}
{% endmacro %}
