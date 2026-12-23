{{ config(alias='bao_cao_tm__bctm_muc', post_hook="{{ reconcile(source('src_ioc__bao_cao_tm', 'bctm_muc'), ['id']) }}") }}
{{ select_except(source('src_ioc__bao_cao_tm', 'bctm_muc'), ['nguoi_sua_ten']) }}
