-- Báo cáo Đề án xã, phường XHCN: loai = 'tc' (tiêu chí) hoặc 'nv' (nhiệm vụ).
select b.id as bao_cao_id, b.loai, b.ma, b.phan, b.ky_ma, b.pct, b.tien_do, b.duyet as trang_thai_duyet,
       b.nop_luc_utc, b.duyet_luc_utc, b.phien_ban, b.ngay_so_lieu
from {{ ref('raw_ioc_dean_xhcn__xh_bao_cao') }} b
