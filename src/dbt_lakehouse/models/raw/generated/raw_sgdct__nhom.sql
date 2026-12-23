{{ config(alias='sgdct__nhom', post_hook="{{ reconcile(source('src_ioc__sgdct', 'nhom'), ['id']) }}") }}
{{ select_except(source('src_ioc__sgdct', 'nhom'), []) }}
