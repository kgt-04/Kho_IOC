{{ config(alias='bieu_han_nop_khong_phat_sinh') }}
-- THIẾU: biểu đang bật hạn nộp (chưa ngừng) mà chưa có tờ khai nào, hoặc tờ khai mới nhất đã cũ hơn
-- `dq_ngay_khong_phat_sinh` ngày (mặc định 60). Là dấu hiệu đơn vị không nộp báo cáo của kỳ phải nộp.
{% set ngay = var('dq_ngay_khong_phat_sinh', 60) %}
with moi as (
    select form_key, count(*) as so_to_khai,
           max(coalesce(ngay_ky, cast(updated_at_utc as date))) as ky_moi_nhat
    from {{ ref('stg_report_sheet') }}
    group by form_key
)
select h.kho, h.ma_bieu, h.chu_ky, b.form_key, b.ten_phong, coalesce(m.so_to_khai, 0) as so_to_khai, m.ky_moi_nhat,
       case when m.form_key is null then 'chua_co_to_khai' else 'khong_phat_sinh_ky_moi' end as nguyen_nhan
from {{ ref('stg_report_han_nop') }} h
join {{ ref('dim_bieu') }} b on b.kho = h.kho and b.ma_bieu = h.ma_bieu
left join moi m on m.form_key = b.form_key
where h.dang_bat and not coalesce(b.da_ngung, false)
  and (m.form_key is null or m.ky_moi_nhat < current_date - interval '{{ ngay }}' day)
