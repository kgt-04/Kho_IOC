{{ config(alias='sdttgct__bieu', post_hook="{{ reconcile(source('src_ioc__sdttgct', 'bieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__sdttgct', 'bieu'), []) }}
