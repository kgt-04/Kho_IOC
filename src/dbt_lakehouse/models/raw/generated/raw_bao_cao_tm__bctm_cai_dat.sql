{{ config(alias='bao_cao_tm__bctm_cai_dat', post_hook="{{ reconcile(source('src_ioc__bao_cao_tm', 'bctm_cai_dat'), ['site']) }}") }}
{{ select_except(source('src_ioc__bao_cao_tm', 'bctm_cai_dat'), []) }}
