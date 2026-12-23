{{ config(alias='tttct__nhom', post_hook="{{ reconcile(source('src_ioc__tttct', 'nhom'), ['id']) }}") }}
{{ select_except(source('src_ioc__tttct', 'nhom'), []) }}
