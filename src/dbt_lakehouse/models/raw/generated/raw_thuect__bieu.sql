{{ config(alias='thuect__bieu', post_hook="{{ reconcile(source('src_ioc__thuect', 'bieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__thuect', 'bieu'), []) }}
