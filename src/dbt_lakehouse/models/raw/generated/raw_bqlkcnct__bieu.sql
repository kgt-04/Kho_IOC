{{ config(alias='bqlkcnct__bieu', post_hook="{{ reconcile(source('src_ioc__bqlkcnct', 'bieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__bqlkcnct', 'bieu'), []) }}
