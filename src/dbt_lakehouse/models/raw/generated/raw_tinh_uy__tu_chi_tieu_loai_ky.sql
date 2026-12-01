{{ config(alias='tinh_uy__tu_chi_tieu_loai_ky', post_hook="{{ reconcile(source('src_ioc__tinh_uy', 'tu_chi_tieu_loai_ky'), ['chi_tieu_id', 'loai_ky']) }}") }}
{{ select_except(source('src_ioc__tinh_uy', 'tu_chi_tieu_loai_ky'), []) }}
