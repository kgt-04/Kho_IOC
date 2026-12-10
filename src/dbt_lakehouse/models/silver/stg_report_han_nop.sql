-- Hạn nộp báo cáo theo biểu: chu kỳ, thứ/ngày/tháng/giờ phải nộp và thời điểm có hiệu lực.
select id as han_nop_id, kho, ma_bieu, bat as dang_bat, chu_ky, thu, ngay, thang, gio,
       bao_cao_ky_truoc, hieu_luc_tu, cap_nhat_luc
from {{ ref('raw_public__report_han_nop') }}
