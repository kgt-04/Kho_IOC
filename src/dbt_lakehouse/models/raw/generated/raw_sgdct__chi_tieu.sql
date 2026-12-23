{{ config(alias='sgdct__chi_tieu', post_hook="{{ reconcile(source('src_ioc__sgdct', 'chi_tieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__sgdct', 'chi_tieu'), []) }}
