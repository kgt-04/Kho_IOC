{{ config(alias='sdttgct__chi_tieu', post_hook="{{ reconcile(source('src_ioc__sdttgct', 'chi_tieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__sdttgct', 'chi_tieu'), []) }}
