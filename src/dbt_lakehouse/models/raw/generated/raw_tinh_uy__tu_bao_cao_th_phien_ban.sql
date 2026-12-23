{{ config(alias='tinh_uy__tu_bao_cao_th_phien_ban', post_hook="{{ reconcile(source('src_ioc__tinh_uy', 'tu_bao_cao_th_phien_ban'), ['id']) }}") }}
{{ select_except(source('src_ioc__tinh_uy', 'tu_bao_cao_th_phien_ban'), ['nguoi_id']) }}
