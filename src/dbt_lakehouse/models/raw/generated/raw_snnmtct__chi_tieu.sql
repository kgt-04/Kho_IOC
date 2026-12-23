{{ config(alias='snnmtct__chi_tieu', post_hook="{{ reconcile(source('src_ioc__snnmtct', 'chi_tieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__snnmtct', 'chi_tieu'), []) }}
