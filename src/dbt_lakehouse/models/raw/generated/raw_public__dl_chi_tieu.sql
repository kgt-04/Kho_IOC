{{ config(alias='public__dl_chi_tieu', post_hook="{{ reconcile(source('src_ioc__public', 'dl_chi_tieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'dl_chi_tieu'), []) }}
