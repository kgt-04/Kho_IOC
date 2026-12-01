{{ config(alias='tinh_uy__tu_ke_hoach', post_hook="{{ reconcile(source('src_ioc__tinh_uy', 'tu_ke_hoach'), ['id']) }}") }}
{{ select_except(source('src_ioc__tinh_uy', 'tu_ke_hoach'), []) }}
