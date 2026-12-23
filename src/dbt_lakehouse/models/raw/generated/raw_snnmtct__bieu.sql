{{ config(alias='snnmtct__bieu', post_hook="{{ reconcile(source('src_ioc__snnmtct', 'bieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__snnmtct', 'bieu'), []) }}
