{{ config(alias='bao_cao_tm__bctm_mau', post_hook="{{ reconcile(source('src_ioc__bao_cao_tm', 'bctm_mau'), ['id']) }}") }}
{{ select_except(source('src_ioc__bao_cao_tm', 'bctm_mau'), ['nguoi_tao_id', 'nguoi_tao', 'nguoi_tao_ten', 'nguoi_sua_ten']) }}
