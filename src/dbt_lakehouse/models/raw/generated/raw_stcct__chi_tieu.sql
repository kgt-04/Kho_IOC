{{ config(alias='stcct__chi_tieu', post_hook="{{ reconcile(source('src_ioc__stcct', 'chi_tieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__stcct', 'chi_tieu'), []) }}
