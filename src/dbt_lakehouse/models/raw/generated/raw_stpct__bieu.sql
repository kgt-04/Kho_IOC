{{ config(alias='stpct__bieu', post_hook="{{ reconcile(source('src_ioc__stpct', 'bieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__stpct', 'bieu'), []) }}
