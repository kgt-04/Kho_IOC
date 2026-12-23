{{ config(alias='bao_cao_tm__bctm_lien_ket', post_hook="{{ reconcile(source('src_ioc__bao_cao_tm', 'bctm_lien_ket'), ['id']) }}") }}
{{ select_except(source('src_ioc__bao_cao_tm', 'bctm_lien_ket'), ['nguoi_sua']) }}
