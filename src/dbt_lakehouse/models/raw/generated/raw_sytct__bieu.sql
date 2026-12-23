{{ config(alias='sytct__bieu', post_hook="{{ reconcile(source('src_ioc__sytct', 'bieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__sytct', 'bieu'), []) }}
