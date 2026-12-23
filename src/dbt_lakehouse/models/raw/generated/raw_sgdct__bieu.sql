{{ config(alias='sgdct__bieu', post_hook="{{ reconcile(source('src_ioc__sgdct', 'bieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__sgdct', 'bieu'), []) }}
