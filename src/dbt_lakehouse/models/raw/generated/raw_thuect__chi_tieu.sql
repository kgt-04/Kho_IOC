{{ config(alias='thuect__chi_tieu', post_hook="{{ reconcile(source('src_ioc__thuect', 'chi_tieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__thuect', 'chi_tieu'), []) }}
