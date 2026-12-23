{{ config(alias='tinh_uy__tu_thong_bao', post_hook="{{ reconcile(source('src_ioc__tinh_uy', 'tu_thong_bao'), ['id']) }}") }}
{{ select_except(source('src_ioc__tinh_uy', 'tu_thong_bao'), ['nguoi_gui_id', 'nguoi_gui']) }}
