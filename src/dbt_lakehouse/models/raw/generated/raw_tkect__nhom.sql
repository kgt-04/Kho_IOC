{{ config(alias='tkect__nhom', post_hook="{{ reconcile(source('src_ioc__tkect', 'nhom'), ['id']) }}") }}
{{ select_except(source('src_ioc__tkect', 'nhom'), []) }}
