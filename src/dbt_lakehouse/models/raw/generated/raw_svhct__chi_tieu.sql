{{ config(alias='svhct__chi_tieu', post_hook="{{ reconcile(source('src_ioc__svhct', 'chi_tieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__svhct', 'chi_tieu'), []) }}
