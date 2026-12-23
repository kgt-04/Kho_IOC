{{ config(alias='bao_cao_tm__bctm_phien_ban', post_hook="{{ reconcile(source('src_ioc__bao_cao_tm', 'bctm_phien_ban'), ['id']) }}") }}
{{ select_except(source('src_ioc__bao_cao_tm', 'bctm_phien_ban'), ['nguoi_id', 'nguoi_ten']) }}
