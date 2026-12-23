{{ config(alias='tinh_uy__tu_mau_bao_cao', post_hook="{{ reconcile(source('src_ioc__tinh_uy', 'tu_mau_bao_cao'), ['id']) }}") }}
{{ select_except(source('src_ioc__tinh_uy', 'tu_mau_bao_cao'), ['nguoi_sua']) }}
