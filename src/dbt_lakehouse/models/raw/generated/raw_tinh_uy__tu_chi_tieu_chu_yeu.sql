{{ config(alias='tinh_uy__tu_chi_tieu_chu_yeu', post_hook="{{ reconcile(source('src_ioc__tinh_uy', 'tu_chi_tieu_chu_yeu'), ['id']) }}") }}
{{ select_except(source('src_ioc__tinh_uy', 'tu_chi_tieu_chu_yeu'), ['nguoi_id']) }}
