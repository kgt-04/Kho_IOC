{{ config(alias='tinh_uy__tu_ke_hoach_dieu_chinh', post_hook="{{ reconcile(source('src_ioc__tinh_uy', 'tu_ke_hoach_dieu_chinh'), ['id']) }}") }}
{{ select_except(source('src_ioc__tinh_uy', 'tu_ke_hoach_dieu_chinh'), ['nguoi_id']) }}
