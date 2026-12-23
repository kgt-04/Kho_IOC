{{ config(alias='sngvct__nhom', post_hook="{{ reconcile(source('src_ioc__sngvct', 'nhom'), ['id']) }}") }}
{{ select_except(source('src_ioc__sngvct', 'nhom'), []) }}
