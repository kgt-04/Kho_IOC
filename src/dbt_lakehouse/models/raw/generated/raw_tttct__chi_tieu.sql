{{ config(alias='tttct__chi_tieu', post_hook="{{ reconcile(source('src_ioc__tttct', 'chi_tieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__tttct', 'chi_tieu'), []) }}
