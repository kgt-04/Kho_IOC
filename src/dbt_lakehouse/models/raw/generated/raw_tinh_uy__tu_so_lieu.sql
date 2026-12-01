{{ config(alias='tinh_uy__tu_so_lieu', post_hook="{{ reconcile(source('src_ioc__tinh_uy', 'tu_so_lieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__tinh_uy', 'tu_so_lieu'), []) }}
