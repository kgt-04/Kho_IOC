{{ config(alias='vpubct__bieu', post_hook="{{ reconcile(source('src_ioc__vpubct', 'bieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__vpubct', 'bieu'), []) }}
