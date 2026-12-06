-- Governance: THẤT BẠI nếu lần đối chiếu MỚI NHẤT của bất kỳ bảng nào không đạt (số dòng / chữ ký / mẫu).
-- Xét riêng mức nhẹ (note='light', bảng nạp tăng dần) và mức checksum toàn bảng: FAIL của lần checksum hằng tuần
-- không bị lần đối chiếu nhẹ hôm sau che mất (sửa: nạp lại với {full_refresh: true, recon_mode: full}).
with x as (
    select *, coalesce(note, 'full') as muc from {{ target.database }}.gov.recon_result
), latest as (
    select target_table, muc, max(checked_at) as checked_at
    from x
    group by target_table, muc
)
select r.target_table, r.muc, r.source_ref, r.src_rows, r.tgt_rows, r.src_sig, r.tgt_sig, r.sample_k, r.sample_match
from x r
join latest l on r.target_table = l.target_table and r.muc = l.muc and r.checked_at = l.checked_at
where r.status <> 'OK'
