{{ config(alias='vpubct__chi_tieu', post_hook="{{ reconcile(source('src_ioc__vpubct', 'chi_tieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__vpubct', 'chi_tieu'), []) }}
