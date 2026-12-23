{{ config(alias='tkect__chi_tieu', post_hook="{{ reconcile(source('src_ioc__tkect', 'chi_tieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__tkect', 'chi_tieu'), []) }}
