{{ config(alias='public__khcn_bao_cao_phien_ban', post_hook="{{ reconcile(source('src_ioc__public', 'khcn_bao_cao_phien_ban'), ['phien_ban']) }}") }}
{{ select_except(source('src_ioc__public', 'khcn_bao_cao_phien_ban'), []) }}
