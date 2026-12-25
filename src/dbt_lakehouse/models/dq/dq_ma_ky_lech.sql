{{ config(alias='ma_ky_lech') }}
-- LỆCH MÃ: mã kỳ của tờ khai sai quy ước (D2026-01-10 ngày, T2026-09 tháng, Q2026-3 quý, N2024 năm),
-- ngày không tồn tại, hoặc tiền tố kỳ không khớp loại kỳ của biểu (biểu theo năm nhưng kỳ dạng ngày...).
with s as (
    select s.sheet_key, s.kho, s.form_key, s.ky, lower(b.loai_ky) as loai_ky_bieu, substr(s.ky, 1, 1) as tien_to,
           (regexp_like(s.ky, '^D[0-9]{4}-[0-9]{2}-[0-9]{2}$') or regexp_like(s.ky, '^T[0-9]{4}-(0[1-9]|1[0-2])$')
            or regexp_like(s.ky, '^Q[0-9]{4}-[1-4]$') or regexp_like(s.ky, '^N[0-9]{4}$')) as dung_dinh_dang,
           s.ky like 'D%' and regexp_like(s.ky, '^D[0-9]{4}-[0-9]{2}-[0-9]{2}$') and try(date(substr(s.ky, 2))) is null as ngay_khong_ton_tai
    from {{ ref('stg_report_sheet') }} s
    left join {{ ref('dim_bieu') }} b on b.form_key = s.form_key
),
t as (
    select sheet_key, kho, form_key, ky, loai_ky_bieu,
           case when ky is null or not coalesce(dung_dinh_dang, false) then 'sai_dinh_dang_ky'
                when coalesce(ngay_khong_ton_tai, false) then 'ngay_khong_ton_tai'
                when tien_to <> case loai_ky_bieu when 'ngay' then 'D' when 'thang' then 'T' when 'quy' then 'Q' when 'nam' then 'N' end
                     then 'lech_loai_ky_voi_bieu' end as nguyen_nhan
    from s
)
select * from t where nguyen_nhan is not null
