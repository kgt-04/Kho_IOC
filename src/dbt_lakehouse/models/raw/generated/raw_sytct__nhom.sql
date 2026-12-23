{{ config(alias='sytct__nhom', post_hook="{{ reconcile(source('src_ioc__sytct', 'nhom'), ['id']) }}") }}
{{ select_except(source('src_ioc__sytct', 'nhom'), []) }}
