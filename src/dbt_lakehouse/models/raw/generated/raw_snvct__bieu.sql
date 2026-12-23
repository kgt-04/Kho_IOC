{{ config(alias='snvct__bieu', post_hook="{{ reconcile(source('src_ioc__snvct', 'bieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__snvct', 'bieu'), []) }}
