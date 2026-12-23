{{ config(alias='stcct__bieu', post_hook="{{ reconcile(source('src_ioc__stcct', 'bieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__stcct', 'bieu'), []) }}
