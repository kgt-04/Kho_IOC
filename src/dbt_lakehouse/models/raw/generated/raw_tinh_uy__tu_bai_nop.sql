{{ config(alias='tinh_uy__tu_bai_nop', post_hook="{{ reconcile(source('src_ioc__tinh_uy', 'tu_bai_nop'), ['id']) }}") }}
{{ select_except(source('src_ioc__tinh_uy', 'tu_bai_nop'), ['nguoi_sua']) }}
