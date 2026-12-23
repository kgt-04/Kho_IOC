{{ config(alias='tkect__bieu', post_hook="{{ reconcile(source('src_ioc__tkect', 'bieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__tkect', 'bieu'), []) }}
