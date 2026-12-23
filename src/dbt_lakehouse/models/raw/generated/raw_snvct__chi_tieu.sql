{{ config(alias='snvct__chi_tieu', post_hook="{{ reconcile(source('src_ioc__snvct', 'chi_tieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__snvct', 'chi_tieu'), []) }}
