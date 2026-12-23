{{ config(alias='sytct__chi_tieu', post_hook="{{ reconcile(source('src_ioc__sytct', 'chi_tieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__sytct', 'chi_tieu'), []) }}
