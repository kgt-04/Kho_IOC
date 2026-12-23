{{ config(alias='tinh_uy__tu_de_cuong_giao', post_hook="{{ reconcile(source('src_ioc__tinh_uy', 'tu_de_cuong_giao'), ['id']) }}") }}
{{ select_except(source('src_ioc__tinh_uy', 'tu_de_cuong_giao'), []) }}
