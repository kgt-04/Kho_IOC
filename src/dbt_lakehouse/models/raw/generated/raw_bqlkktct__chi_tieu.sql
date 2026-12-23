{{ config(alias='bqlkktct__chi_tieu', post_hook="{{ reconcile(source('src_ioc__bqlkktct', 'chi_tieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__bqlkktct', 'chi_tieu'), []) }}
