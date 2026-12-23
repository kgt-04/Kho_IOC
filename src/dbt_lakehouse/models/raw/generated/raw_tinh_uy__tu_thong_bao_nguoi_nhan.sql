{{ config(alias='tinh_uy__tu_thong_bao_nguoi_nhan', post_hook="{{ reconcile(source('src_ioc__tinh_uy', 'tu_thong_bao_nguoi_nhan'), ['id']) }}") }}
{{ select_except(source('src_ioc__tinh_uy', 'tu_thong_bao_nguoi_nhan'), []) }}
