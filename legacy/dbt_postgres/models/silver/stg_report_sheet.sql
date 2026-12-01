{% set cols = ['sheet_key', 'form_key', 'kho', 'sheet_id', 'form_id', 'ky', 'ngay_ky', 'trang_thai', 'current_version', 'submitted_version', 'approved_version', 'submitted_at_utc', 'submitted_by', 'submitted_to', 'approved_at_utc', 'approved_by', 'returned_at_utc', 'returned_by', 'changed_at_utc', 'changed_by', 'nguon_tao', 'created_at_utc', 'updated_at_utc'] %}
-- CANONICAL (dbt contract): tờ khai = biểu × kỳ. Trạng thái chuẩn: nhap | cho_duyet | da_duyet | tra_lai | chua_phat_sinh.
with u as (
  {{ union_engines('report_sheet', ['id','form_id','period','current_version','approved_version','status',
     'submitted_version','submitted_at_utc','submitted_by','submitted_to','approved_at_utc','approved_by',
     'returned_at_utc','returned_by','changed_at_utc','changed_by','source','created_at_utc','updated_at_utc']) }}
),
native as (
  select
      (kho || ':' || id::text)::text            as sheet_key,
      (kho || ':' || form_id::text)::text       as form_key,
      kho::text                                 as kho,
      id                                        as sheet_id,
      form_id,
      period::text                              as ky,
      (case when period ~ '^D[0-9]{4}-[0-9]{2}-[0-9]{2}$'
            then to_date(substr(period, 2), 'YYYY-MM-DD') end)::date as ngay_ky,
      coalesce(status, 'chua_phat_sinh')::text  as trang_thai,
      current_version::integer                  as current_version,
      submitted_version::integer                as submitted_version,
      approved_version::integer                 as approved_version,
      submitted_at_utc::timestamp               as submitted_at_utc,
      submitted_by::text                        as submitted_by,
      submitted_to::text                        as submitted_to,
      approved_at_utc::timestamp                as approved_at_utc,
      approved_by::text                         as approved_by,
      returned_at_utc::timestamp                as returned_at_utc,
      returned_by::text                         as returned_by,
      changed_at_utc::timestamp                 as changed_at_utc,
      changed_by::text                          as changed_by,
      source::text                              as nguon_tao,
      created_at_utc::timestamp                 as created_at_utc,
      updated_at_utc::timestamp                 as updated_at_utc
  from u
)
select {{ cols | join(', ') }} from native
{% if var('ext_sources', []) %}union all
{{ union_ext('report_sheet', cols) }}{% endif %}
