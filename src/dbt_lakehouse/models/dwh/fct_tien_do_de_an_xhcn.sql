-- Báo cáo Đề án XHCN: loai = 'nv' (nhiệm vụ, ma = mã nhiệm vụ) hoặc 'tc' (tiêu chí, ma = số thứ tự tiêu chí).
select b.bao_cao_id, b.loai, b.ma, nv.ten as ten_nhiem_vu, tc.ten as ten_tieu_chi, b.phan, b.ky_ma,
       b.pct, b.tien_do, b.trang_thai_duyet, b.nop_luc_utc, b.duyet_luc_utc, b.phien_ban, b.ngay_so_lieu
from {{ ref('stg_de_an_xhcn_bao_cao') }} b
left join {{ ref('raw_ioc_dean_xhcn__xh_nhiem_vu') }} nv on b.loai = 'nv' and nv.ma = b.ma
left join {{ ref('raw_ioc_dean_xhcn__xh_tieu_chi') }} tc on b.loai = 'tc' and cast(tc.tt as varchar) = b.ma
