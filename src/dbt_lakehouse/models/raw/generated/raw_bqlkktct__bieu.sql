{{ config(alias='bqlkktct__bieu', post_hook="{{ reconcile(source('src_ioc__bqlkktct', 'bieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__bqlkktct', 'bieu'), []) }}
