{{ config(alias='bao_cao_tm__bctm_bao_cao', post_hook="{{ reconcile(source('src_ioc__bao_cao_tm', 'bctm_bao_cao'), ['id']) }}") }}
{{ select_except(source('src_ioc__bao_cao_tm', 'bctm_bao_cao'), ['nguoi_tao_id', 'nguoi_tao', 'nguoi_tao_ten']) }}
