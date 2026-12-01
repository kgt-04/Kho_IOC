-- Nhật ký nghiệp vụ. Bỏ cột `detail` (văn bản tự do, có thể chứa tên/định danh).
select
    id as audit_id, tenant_id, actor_user_id, action,
    split_part(action, '.', 1)                  as nhom_hanh_dong,
    (action like 'ui.%')                        as la_hanh_vi_giao_dien,
    target_type, target_id, result as ket_qua, scope_store as kho,
    created_at_utc,
    created_at_utc::date                        as ngay
from {{ ref('raw_public__audit_record') }}
