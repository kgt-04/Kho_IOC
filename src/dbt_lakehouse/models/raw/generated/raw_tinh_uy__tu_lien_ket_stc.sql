{{ config(alias='tinh_uy__tu_lien_ket_stc', post_hook="{{ reconcile(source('src_ioc__tinh_uy', 'tu_lien_ket_stc'), ['id']) }}") }}
{{ select_except(source('src_ioc__tinh_uy', 'tu_lien_ket_stc'), []) }}
