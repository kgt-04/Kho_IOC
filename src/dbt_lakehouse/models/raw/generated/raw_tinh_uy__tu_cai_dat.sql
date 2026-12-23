{{ config(alias='tinh_uy__tu_cai_dat', post_hook="{{ reconcile(source('src_ioc__tinh_uy', 'tu_cai_dat'), ['khoa']) }}") }}
{{ select_except(source('src_ioc__tinh_uy', 'tu_cai_dat'), []) }}
