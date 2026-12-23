{{ config(alias='public__ttcntt_bao_cao_phien_ban', post_hook="{{ reconcile(source('src_ioc__public', 'ttcntt_bao_cao_phien_ban'), ['phien_ban']) }}") }}
{{ select_except(source('src_ioc__public', 'ttcntt_bao_cao_phien_ban'), []) }}
