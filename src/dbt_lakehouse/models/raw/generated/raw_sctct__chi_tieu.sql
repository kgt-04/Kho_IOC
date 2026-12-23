{{ config(alias='sctct__chi_tieu', post_hook="{{ reconcile(source('src_ioc__sctct', 'chi_tieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__sctct', 'chi_tieu'), []) }}
