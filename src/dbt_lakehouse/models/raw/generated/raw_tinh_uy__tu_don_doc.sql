{{ config(alias='tinh_uy__tu_don_doc', post_hook="{{ reconcile(source('src_ioc__tinh_uy', 'tu_don_doc'), ['id']) }}") }}
{{ select_except(source('src_ioc__tinh_uy', 'tu_don_doc'), ['nguoi_id']) }}
