{{ config(alias='tinh_uy__tu_van_ban', post_hook="{{ reconcile(source('src_ioc__tinh_uy', 'tu_van_ban'), ['id']) }}") }}
{{ select_except(source('src_ioc__tinh_uy', 'tu_van_ban'), []) }}
