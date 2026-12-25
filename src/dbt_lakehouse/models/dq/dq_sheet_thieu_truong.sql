{{ config(alias='sheet_thieu_truong') }}
-- THIẾU: tờ khai thiếu trường theo trạng thái (đã trình mà không có thời điểm trình; đã duyệt mà không có
-- thời điểm hoặc người duyệt; bị trả lại mà không có thời điểm trả; kỳ dạng ngày mà không đọc được ngày).
with t as (
    select sheet_key, kho, form_key, ky, trang_thai, nguon_tao,
           array_join(filter(array[
               if(coalesce(trim(ky), '') = '', 'ky', null),
               if(ky like 'D%' and ngay_ky is null, 'ngay_ky', null),
               if(trang_thai in ('cho_duyet', 'da_duyet') and submitted_at_utc is null, 'submitted_at_utc', null),
               if(trang_thai = 'da_duyet' and approved_at_utc is null, 'approved_at_utc', null),
               if(trang_thai = 'da_duyet' and coalesce(trim(approved_by), '') = '', 'approved_by', null),
               if(trang_thai = 'tra_lai' and returned_at_utc is null, 'returned_at_utc', null)
           ], x -> x is not null), ', ') as truong_thieu
    from {{ ref('stg_report_sheet') }}
)
select * from t where truong_thieu <> ''
