{{ config(alias='public__dl_bo', post_hook="{{ reconcile(source('src_ioc__public', 'dl_bo'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'dl_bo'), []) }}
