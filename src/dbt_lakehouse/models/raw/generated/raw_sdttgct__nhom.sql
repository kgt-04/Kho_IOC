{{ config(alias='sdttgct__nhom', post_hook="{{ reconcile(source('src_ioc__sdttgct', 'nhom'), ['id']) }}") }}
{{ select_except(source('src_ioc__sdttgct', 'nhom'), []) }}
