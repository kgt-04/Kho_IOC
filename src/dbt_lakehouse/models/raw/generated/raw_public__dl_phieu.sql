{{ config(alias='public__dl_phieu', post_hook="{{ reconcile(source('src_ioc__public', 'dl_phieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'dl_phieu'), []) }}
