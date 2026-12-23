{{ config(alias='svhct__bieu', post_hook="{{ reconcile(source('src_ioc__svhct', 'bieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__svhct', 'bieu'), []) }}
