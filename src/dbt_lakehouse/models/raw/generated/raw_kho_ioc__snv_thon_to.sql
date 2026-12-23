{{ config(alias='kho_ioc__snv_thon_to', post_hook="{{ reconcile(source('src_ioc__kho_ioc', 'snv_thon_to'), ['thu_tu']) }}") }}
{{ select_except(source('src_ioc__kho_ioc', 'snv_thon_to'), ['mat_do_nguoi_km', 'ho_va_ten_bi_thu_chi_bo', 'so_dien_thoai_bi_thu_chi_bo', 'ho_va_ten_truong_thon_to_truong', 'so_dien_thoai_truong_thon_to_truong']) }}
