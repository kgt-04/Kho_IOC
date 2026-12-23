{{ config(alias='sngvct__bieu', post_hook="{{ reconcile(source('src_ioc__sngvct', 'bieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__sngvct', 'bieu'), []) }}
