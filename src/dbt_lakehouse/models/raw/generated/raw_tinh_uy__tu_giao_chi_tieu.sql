{{ config(alias='tinh_uy__tu_giao_chi_tieu', post_hook="{{ reconcile(source('src_ioc__tinh_uy', 'tu_giao_chi_tieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__tinh_uy', 'tu_giao_chi_tieu'), []) }}
