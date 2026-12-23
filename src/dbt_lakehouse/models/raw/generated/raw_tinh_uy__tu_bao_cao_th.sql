{{ config(alias='tinh_uy__tu_bao_cao_th', post_hook="{{ reconcile(source('src_ioc__tinh_uy', 'tu_bao_cao_th'), ['id']) }}") }}
{{ select_except(source('src_ioc__tinh_uy', 'tu_bao_cao_th'), ['nguoi_phu_trach_id', 'nguoi_phu_trach', 'nguoi_tao']) }}
