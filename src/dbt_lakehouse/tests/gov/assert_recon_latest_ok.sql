-- Governance: THẤT BẠI nếu lần đối chiếu MỚI NHẤT của bất kỳ bảng nào không đạt (số dòng / chữ ký / mẫu)
with latest as (
    select target_table, max(checked_at) as checked_at
    from {{ target.database }}.gov.recon_result
    group by target_table
)
select r.target_table, r.source_ref, r.src_rows, r.tgt_rows, r.src_sig, r.tgt_sig, r.sample_k, r.sample_match
from {{ target.database }}.gov.recon_result r
join latest l on r.target_table = l.target_table and r.checked_at = l.checked_at
where r.status <> 'OK'
