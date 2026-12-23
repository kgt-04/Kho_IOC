{{ config(alias='sxdct__bieu', post_hook="{{ reconcile(source('src_ioc__sxdct', 'bieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__sxdct', 'bieu'), []) }}
