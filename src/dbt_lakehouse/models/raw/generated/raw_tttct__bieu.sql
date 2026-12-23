{{ config(alias='tttct__bieu', post_hook="{{ reconcile(source('src_ioc__tttct', 'bieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__tttct', 'bieu'), []) }}
