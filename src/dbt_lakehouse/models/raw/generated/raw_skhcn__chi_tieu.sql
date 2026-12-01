{{ config(alias='skhcn__chi_tieu', post_hook="{{ reconcile(source('src_ioc__skhcn', 'chi_tieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__skhcn', 'chi_tieu'), []) }}
