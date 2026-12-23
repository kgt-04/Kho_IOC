{{ config(alias='svhct__nhom', post_hook="{{ reconcile(source('src_ioc__svhct', 'nhom'), ['id']) }}") }}
{{ select_except(source('src_ioc__svhct', 'nhom'), []) }}
