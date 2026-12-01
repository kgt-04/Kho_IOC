-- Người dùng + đơn vị chính. KHÔNG có mật khẩu/email/SĐT/CCCD/ngày sinh.
select
    u.user_id, u.user_name, u.display_name, u.ma_can_bo, u.ma_nhom_quyen,
    u.trang_thai_code, u.da_xoa,
    uo.org_unit_id as don_vi_chinh_id, d.ten_don_vi as don_vi_chinh, uo.ten_chuc_vu, uo.ten_chuc_danh
from {{ ref('stg_nguoi_dung') }} u
left join {{ ref('stg_user_org_unit') }} uo on uo.user_id = u.user_id and uo.is_primary and not uo.da_xoa
left join {{ ref('dim_don_vi') }} d on d.org_unit_id = uo.org_unit_id
