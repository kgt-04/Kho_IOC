{{ config(alias='bqlkcnct__chi_tieu', post_hook="{{ reconcile(source('src_ioc__bqlkcnct', 'chi_tieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__bqlkcnct', 'chi_tieu'), []) }}
