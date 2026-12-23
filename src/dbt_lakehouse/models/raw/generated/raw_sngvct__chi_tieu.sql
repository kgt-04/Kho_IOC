{{ config(alias='sngvct__chi_tieu', post_hook="{{ reconcile(source('src_ioc__sngvct', 'chi_tieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__sngvct', 'chi_tieu'), []) }}
