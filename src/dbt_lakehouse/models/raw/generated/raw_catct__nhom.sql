{{ config(alias='catct__nhom', post_hook="{{ reconcile(source('src_ioc__catct', 'nhom'), ['id']) }}") }}
{{ select_except(source('src_ioc__catct', 'nhom'), []) }}
