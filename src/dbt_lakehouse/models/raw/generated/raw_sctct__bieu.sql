{{ config(alias='sctct__bieu', post_hook="{{ reconcile(source('src_ioc__sctct', 'bieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__sctct', 'bieu'), []) }}
