{{ config(alias='catct__bieu', post_hook="{{ reconcile(source('src_ioc__catct', 'bieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__catct', 'bieu'), []) }}
