{{ config(alias='tinh_uy__tu_so_lieu_lich_su', post_hook="{{ reconcile(source('src_ioc__tinh_uy', 'tu_so_lieu_lich_su'), ['id']) }}") }}
{{ select_except(source('src_ioc__tinh_uy', 'tu_so_lieu_lich_su'), ['nguoi_id']) }}
