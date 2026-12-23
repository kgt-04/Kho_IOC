{{ config(alias='vpubct__nhom', post_hook="{{ reconcile(source('src_ioc__vpubct', 'nhom'), ['id']) }}") }}
{{ select_except(source('src_ioc__vpubct', 'nhom'), []) }}
