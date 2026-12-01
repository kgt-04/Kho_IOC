{{ config(alias='tinh_uy__tu_nhom', post_hook="{{ reconcile(source('src_ioc__tinh_uy', 'tu_nhom'), ['id']) }}") }}
{{ select_except(source('src_ioc__tinh_uy', 'tu_nhom'), []) }}
