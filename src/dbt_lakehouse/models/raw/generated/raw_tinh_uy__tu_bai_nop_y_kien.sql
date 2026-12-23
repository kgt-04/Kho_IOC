{{ config(alias='tinh_uy__tu_bai_nop_y_kien', post_hook="{{ reconcile(source('src_ioc__tinh_uy', 'tu_bai_nop_y_kien'), ['id']) }}") }}
{{ select_except(source('src_ioc__tinh_uy', 'tu_bai_nop_y_kien'), ['nguoi_id']) }}
