{{ config(alias='tinh_uy__tu_ky', post_hook="{{ reconcile(source('src_ioc__tinh_uy', 'tu_ky'), ['ma']) }}") }}
{{ select_except(source('src_ioc__tinh_uy', 'tu_ky'), []) }}
