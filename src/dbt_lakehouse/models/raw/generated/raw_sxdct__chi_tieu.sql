{{ config(alias='sxdct__chi_tieu', post_hook="{{ reconcile(source('src_ioc__sxdct', 'chi_tieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__sxdct', 'chi_tieu'), []) }}
