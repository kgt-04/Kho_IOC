{% set cols = ['sheet_key', 'form_key', 'kho', 'sheet_id', 'form_id', 'ky', 'ngay_ky', 'trang_thai', 'current_version', 'submitted_version', 'approved_version', 'submitted_at_utc', 'submitted_by', 'submitted_to', 'approved_at_utc', 'approved_by', 'returned_at_utc', 'returned_by', 'changed_at_utc', 'changed_by', 'nguon_tao', 'created_at_utc', 'updated_at_utc'] %}
-- CANONICAL (contract enforced): tờ khai = biểu × kỳ. Trạng thái: nhap | cho_duyet | da_duyet | tra_lai | chua_phat_sinh.
with u as (
  {{ union_engines('report_sheet', ['id','form_id','period','current_version','approved_version','status',
     'submitted_version','submitted_at_utc','submitted_by','submitted_to','approved_at_utc','approved_by',
     'returned_at_utc','returned_by','changed_at_utc','changed_by','source','created_at_utc','updated_at_utc']) }}
),
native as (
  select
      kho || ':' || cast(id as varchar)                    as sheet_key,
      kho || ':' || cast(form_id as varchar)               as form_key,
      kho,
      id                                                   as sheet_id,
      form_id,
      period                                               as ky,
      case when regexp_like(period, '^D[0-9]{4}-[0-9]{2}-[0-9]{2}$')
           then date(substr(period, 2)) end                as ngay_ky,
      coalesce(status, 'chua_phat_sinh')                   as trang_thai,
      current_version, submitted_version, approved_version,
      submitted_at_utc, submitted_by, submitted_to,
      approved_at_utc,  approved_by,
      returned_at_utc,  returned_by,
      changed_at_utc,   changed_by,
      source                                               as nguon_tao,
      created_at_utc, updated_at_utc
  from u
)
select {{ cols | join(', ') }} from native
{% if var('ext_sources', []) %}union all
{{ union_ext('report_sheet', cols) }}{% endif %}
