{{ config(alias='bieu_thieu_truong') }}
-- THIẾU: biểu thiếu trường bắt buộc (mã biểu, tên biểu, mã phòng, loại kỳ). truong_thieu liệt kê các trường rỗng.
with t as (
    select form_key, kho, ma_bieu, ten_bieu,
           array_join(filter(array[
               if(coalesce(trim(ma_bieu), '')  = '', 'ma_bieu', null),
               if(coalesce(trim(ten_bieu), '') = '', 'ten_bieu', null),
               if(coalesce(trim(ma_phong), '') = '', 'ma_phong', null),
               if(coalesce(trim(loai_ky), '')  = '', 'loai_ky', null)
           ], x -> x is not null), ', ') as truong_thieu
    from {{ ref('dim_bieu') }}
)
select * from t where truong_thieu <> ''
