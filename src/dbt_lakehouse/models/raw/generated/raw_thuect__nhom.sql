{{ config(alias='thuect__nhom', post_hook="{{ reconcile(source('src_ioc__thuect', 'nhom'), ['id']) }}") }}
{{ select_except(source('src_ioc__thuect', 'nhom'), []) }}
