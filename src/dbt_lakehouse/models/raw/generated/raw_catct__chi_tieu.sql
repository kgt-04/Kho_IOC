{{ config(alias='catct__chi_tieu', post_hook="{{ reconcile(source('src_ioc__catct', 'chi_tieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__catct', 'chi_tieu'), []) }}
