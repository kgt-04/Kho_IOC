{{ config(alias='tinh_uy__tu_van_ban_chi_tieu', post_hook="{{ reconcile(source('src_ioc__tinh_uy', 'tu_van_ban_chi_tieu'), ['van_ban_id', 'chi_tieu_id']) }}") }}
{{ select_except(source('src_ioc__tinh_uy', 'tu_van_ban_chi_tieu'), []) }}
